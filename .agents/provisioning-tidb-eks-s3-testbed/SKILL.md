---
name: provisioning-tidb-eks-s3-testbed
description: Use when building or repairing a TiDB or TiCI test environment on Amazon EKS that needs EBS CSI storage, an S3 Object Lock bucket, IRSA-based S3 access, TLS-enabled TiDB or TiCI wiring, and manifest rollout checks.
---

# Provisioning TiDB EKS S3 Testbed

## Overview

This skill standardizes a narrow AWS workflow: create an EKS cluster for TiDB tests, enable EBS CSI-backed storage, create an Object Lock S3 bucket without default retention, wire IRSA for a Kubernetes service account, enable cluster-wide TiDB TLS, and deploy or repair TiDB/TiCI manifests.

Prefer AWS-managed EKS add-ons and explicit verification after each step. Do not assume a manifest is correct just because `kubectl apply` succeeded.

## When to Use

- Creating a fresh TiDB or TiCI testbed on EKS in AWS
- Repairing S3 access for workloads that should use IRSA
- Enabling TiDB cluster TLS and making TiCI meta trust the TiDB CA
- Diagnosing TiDB/TiCI rollout failures caused by missing `StorageClass`, wrong role annotation, or wrong bucket permissions
- Creating a test bucket that must have Object Lock enabled but no default retention

Do not use this skill for generic Kubernetes application deploys with no AWS S3 or EBS CSI requirements.

## Workflow

### 1. Confirm base AWS and cluster context

Resolve:

- `AWS_PROFILE`
- region
- AWS account ID
- target EKS cluster name

Validate credentials first:

```bash
AWS_PROFILE=<profile> aws sts get-caller-identity --region <region>
```

If the cluster already exists, get the OIDC issuer:

```bash
AWS_PROFILE=<profile> aws eks describe-cluster \
  --name <cluster> \
  --region <region> \
  --query 'cluster.identity.oidc.issuer' \
  --output text
```

### 2. Create or verify the EKS cluster

Prefer `eksctl` with a checked-in config. Use:

- Kubernetes `1.35`
- managed nodegroups
- `withOIDC: true`
- AWS-managed `aws-ebs-csi-driver` add-on

Verify cluster and nodes:

```bash
AWS_PROFILE=<profile> aws eks describe-cluster \
  --name <cluster> \
  --region <region> \
  --query 'cluster.{status:status,version:version,platformVersion:platformVersion}'

kubectl get nodes
```

### 3. Verify EBS CSI, not just EBS in general

Check the add-on:

```bash
AWS_PROFILE=<profile> aws eks describe-addon \
  --cluster-name <cluster> \
  --region <region> \
  --addon-name aws-ebs-csi-driver \
  --query 'addon.{status:status,addonVersion:addonVersion}'
```

Check pods:

```bash
kubectl -n kube-system get pods -l app.kubernetes.io/name=aws-ebs-csi-driver -o wide
```

If the cluster only has legacy `gp2` or another in-tree provisioner, create a CSI-backed default storage class such as:

- name: `ebs-gp3`
- provisioner: `ebs.csi.aws.com`
- `volumeBindingMode: WaitForFirstConsumer`
- `allowVolumeExpansion: true`

Verify:

```bash
kubectl get storageclass
```

### 4. Create an Object Lock bucket without default retention

Object Lock must be enabled at bucket creation time.

Create:

```bash
AWS_PROFILE=<profile> aws s3api create-bucket \
  --bucket <bucket> \
  --region <region> \
  --create-bucket-configuration LocationConstraint=<region> \
  --object-lock-enabled-for-bucket
```

Optionally tag it for cleanup.

Verify:

```bash
AWS_PROFILE=<profile> aws s3api get-object-lock-configuration --bucket <bucket>
AWS_PROFILE=<profile> aws s3api get-bucket-versioning --bucket <bucket>
```

Expected:

- `ObjectLockEnabled=Enabled`
- no `Rule` under `ObjectLockConfiguration`
- versioning enabled

### 5. Create IAM policy and IRSA role for the workload service account

For bucket-level listing plus object access under a prefix, use this pattern:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "ListBucket",
      "Effect": "Allow",
      "Action": [
        "s3:ListBucket",
        "s3:ListBucketMultipartUploads"
      ],
      "Resource": "arn:aws:s3:::<bucket>"
    },
    {
      "Sid": "ObjectRW",
      "Effect": "Allow",
      "Action": [
        "s3:GetObject",
        "s3:PutObject",
        "s3:AbortMultipartUpload",
        "s3:ListMultipartUploadParts"
      ],
      "Resource": "arn:aws:s3:::<bucket>/<prefix>/*"
    }
  ]
}
```

Trust policy pattern:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Federated": "arn:aws:iam::<account-id>:oidc-provider/<issuer-without-https>"
      },
      "Action": "sts:AssumeRoleWithWebIdentity",
      "Condition": {
        "StringEquals": {
          "<issuer-without-https>:aud": "sts.amazonaws.com",
          "<issuer-without-https>:sub": "system:serviceaccount:<namespace>:<service-account>"
        }
      }
    }
  ]
}
```

Create the policy, role, and attachment with `aws iam create-policy`, `create-role`, and `attach-role-policy`.

### 6. Create the Kubernetes service account for IRSA

Use a dedicated service account:

```yaml
apiVersion: v1
kind: ServiceAccount
metadata:
  name: <service-account>
  namespace: <namespace>
  annotations:
    eks.amazonaws.com/role-arn: arn:aws:iam::<account-id>:role/<role-name>
```

Apply it and verify:

```bash
kubectl -n <namespace> get sa <service-account> -o yaml
```

### 7. Enable TiDB TLS before expecting TLS-aware workloads to start

If the testbed needs cluster-wide TiDB TLS, install or verify `cert-manager` first. Then create the CA, server, and client certificates before applying the final `TidbCluster` spec.

Expected `TidbCluster` fields:

```yaml
spec:
  tlsCluster: {}
  tidb:
    tlsClient:
      enabled: true
      disableClientAuthn: true
      skipInternalClientCA: true
```

Expected Secret names for a cluster named `<cluster>`:

- `<cluster>-ca-secret`
- `<cluster>-tidb-server-secret`
- `<cluster>-tidb-client-secret`

Verify the Secrets exist before checking pod rollout:

```bash
kubectl -n <namespace> get secret
kubectl -n <namespace> get certificate,issuer
```

If you enable `tlsCluster` or `tidb.tlsClient` without the matching Secrets, PD or TiDB pods can fail early on missing secret mounts instead of reaching process startup.

### 8. Deploy TiDB or TiCI manifests carefully

Before applying:

- confirm manifest namespace
- confirm `serviceAccount` fields reference the IRSA-enabled service account
- confirm any `metadata.annotations.eks.amazonaws.com/role-arn` values are not stale
- replace nonexistent storage classes such as `auto-ebs-sc` with the actual cluster class such as `ebs-gp3`
- if the manifest defines `spec.tici.changefeed.sinkURI`, verify the query string includes at least `force-path-style=false`, `protocol=canal-json`, `enable-tidb-extension=true`, `output-row-key=true`, and `use-table-id-as-path=true`
- if TiDB TLS is enabled and `tici.meta` talks to TiDB, mount the cluster CA into TiCI meta and override the generated config so it does not rely on the system CA bundle

Apply:

```bash
kubectl apply -n <namespace> -f <manifest.yaml>
```

Verify immediately:

```bash
kubectl -n <namespace> get pods,pvc,sts
kubectl -n <namespace> get events --sort-by=.lastTimestamp | tail -n 20
```

For a TLS-enabled TiCI meta container, use a pattern like:

```yaml
tici:
  meta:
    additionalVolumeMounts:
    - mountPath: /var/lib/tici-ca
      name: tidb-ca
      readOnly: true
    additionalVolumes:
    - name: tidb-ca
      secret:
        secretName: <cluster>-ca-secret
        items:
        - key: ca.crt
          path: ca.crt
    config: |
      [tidb-server]
      dsns = ["mysql://root:${password}@<cluster>-tidb:4000"]
      cert-path = "/var/lib/tici-ca/ca.crt"
```

Use an explicit TiDB username and password in `dsns`. Do not assume an anonymous DSN will still work once you require TLS-aware clients.

For a TiCI changefeed sink, use a pattern like:

```yaml
tici:
  changefeed:
    changefeedID: tici-replication-task
    enable: true
    sinkURI: s3://<bucket>/<prefix>/cdc?force-path-style=false&protocol=canal-json&enable-tidb-extension=true&output-row-key=true&use-table-id-as-path=true
```

Treat those five query parameters as the minimum required set. Extra query parameters may be added, but do not drop any of the required ones when rewriting the URI.

Verify the generated pod and config, not just the custom resource:

```bash
kubectl -n <namespace> get pod <cluster>-tici-meta-0 -o yaml
kubectl -n <namespace> get configmap <cluster>-tici-meta-<hash> -o yaml
kubectl -n <namespace> logs <cluster>-tici-meta-0
kubectl -n <namespace> logs <cluster>-tici-worker-0
kubectl -n <namespace> get tidbcluster <cluster> -o yaml
```

If `tici.meta.replicas > 1`, do not assume ordinal `0` is the active leader. Compare the meta pod logs and identify which replica actually became leader before debugging worker connectivity.

### 9. Interpret the common blockers

If PVC says:

- `storageclass.storage.k8s.io "<name>" not found`

Then the manifest references a missing `StorageClass`. Fix the manifest and recreate the affected workload if a stale PVC or StatefulSet template already captured the wrong class.

If PVC says:

- `WaitForFirstConsumer`
- `WaitForPodScheduled`

And the pod remains pending, inspect the pod:

```bash
kubectl -n <namespace> describe pod <pod>
```

Common follow-up:

- `Insufficient cpu`

This means the storage issue is fixed and the next bottleneck is cluster capacity. Either scale nodes or lower requests for the test workload.

If pod events say:

- `secret "<cluster>-tidb-client-secret" not found`

Then cluster TLS is enabled in the manifest, but the expected client TLS Secret was not provisioned in the namespace or the workload template still points at stale secret wiring.

If `tici-meta` logs say:

- `certificate verify failed`
- `unable to get local issuer certificate`

Then TiCI meta is trying to verify TiDB with a CA file it does not trust. Check both:

- `spec.tici.meta.additionalVolumes` / `additionalVolumeMounts`
- `[tidb-server] cert-path` in the generated meta config

If `tici-meta` logs show authentication failures after TLS is fixed, inspect `[tidb-server].dsns` and confirm the configured username and password are correct for the TiDB instance.

If the stored `TidbCluster.spec.tici.changefeed.sinkURI` omits any required query parameter, treat that as manifest drift first. Fix the source manifest and re-apply it before debugging downstream CDC or S3 object-layout behavior.

If `tici-worker` logs show:

- `connect to meta leader failed`
- `Connection refused (os error 111)`

while the `TidbCluster` is already `Ready=True`, check whether the workers are still pinned to a stale meta leader address such as `<cluster>-tici-meta-0...` even though a different meta replica became leader. Inspect the logs of all `tici-meta` replicas, identify the current leader, and if workers keep dialing the stale address, delete the worker pods so they reconnect and rediscover the active leader.

### 10. Recreate stale state when templates were wrong

If a `TidbCluster` or `StatefulSet` was first created with the wrong `StorageClass`, later `kubectl apply` may update the CR spec but not repair the already-created PVC or `volumeClaimTemplates`.

Check both:

```bash
kubectl -n <namespace> get tidbcluster <name> -o yaml
kubectl -n <namespace> get sts <statefulset> -o yaml
```

If the `StatefulSet` template still holds the old class, old TLS Secret mount, or old TiCI meta CA mount, delete the broken workload objects and recreate from the corrected manifest. Be careful: this is destructive to that test deployment.

After repairing TiCI meta CA trust or after leader-election changes in a multi-meta layout, a stale worker pod may remain stuck on old watch state or a stale leader address. If meta is healthy but the worker does not reconnect, delete the worker pod and let it restart from the corrected spec.

## Quick Checks

```bash
kubectl get storageclass
kubectl -n kube-system get pods -l app.kubernetes.io/name=aws-ebs-csi-driver
kubectl -n <namespace> get sa <service-account> -o yaml
kubectl -n <namespace> get secret
kubectl -n <namespace> get pods,pvc,sts
kubectl -n <namespace> logs <cluster>-tici-meta-0
kubectl -n <namespace> logs <cluster>-tici-worker-0
```

## Common Mistakes

- Using `kubectl apply` success as proof the workload is healthy
- Enabling Object Lock after bucket creation instead of at creation time
- Forgetting that Object Lock without a `Rule` means no default retention, which is sometimes the desired state
- Leaving a stale role annotation like `access-s3` after creating a new IRSA role
- Enabling `tlsCluster` or `tidb.tlsClient` before creating the matching TiDB TLS Secrets
- Assuming the OS CA bundle already trusts a self-signed TiDB CA created for the test cluster
- Leaving `tici.meta` on a DSN with no password or on the wrong `cert-path` after enabling TiDB TLS
- Assuming `<cluster>-tici-meta-0` is always the active TiCI meta leader when multiple meta replicas are enabled
- Assuming `TidbCluster Ready=True` guarantees TiCI workers have already re-resolved the current meta leader
- Rewriting `spec.tici.changefeed.sinkURI` and dropping one of the required query parameters, especially `use-table-id-as-path=true`
- Assuming changing the custom resource automatically repairs an already-created PVC template
- Forgetting that `WaitForFirstConsumer` is normal for `ebs.csi.aws.com` classes
