# Murmr Backend Setup

## Part of Murmr

- [murmr-mobile-app](https://github.com/oliverkiranbrown/murmr-mobile-app) — the Flutter + Matrix client that connects to this homeserver
- [murmr-website](https://github.com/oliverkiranbrown/murmr-website) — the marketing and waitlist site

## Background

With murmr, we're firmly committed to our user's digital soverignity and want to embed these values in the stack of technologies we use to develop our application. Given these values, rather than locking our user's data away in a private database, we'll use the [matrix] protocol's free and open-source Element Server Suite. 

To set yourself up for local development, please follow the guide below:


## Single Node Kubernetes Clusters

Pick a single-node cluster to run this on:

- **Linux** — [kind](https://kind.sigs.k8s.io/docs/user/quick-start/) on a laptop, [k3s](https://k3s.io/) on a virtual machine. [k9s](https://k9scli.io/) is handy for watching pods in a TUI.
- **macOS / Windows** — [Rancher Desktop](https://rancher-desktop.io/) gives you a GUI and runs k3s underneath.

Then install kubectl from [kubernetes.io](https://kubernetes.io/docs/tasks/tools/) and Helm from [helm.sh](https://helm.sh/docs/intro/install/), and point kubectl at your cluster with `kubectl config use-context rancher-desktop` (Rancher) or `kubectl config use-context kind-<cluster name>` (kind).

For a laptop, point the hostnames in `hostnames.yaml` at `*.murmr.localhost` with `serverName: murmr.localhost`. The committed values use `example.com` placeholders, which is what you want for a real deployment.

#### Setup

Follow the [ESS Community README](https://github.com/element-hq/ess-helm/tree/main?tab=readme-ov-file#setting-up-the-stack). Murmr requires some custom state events and the configuration of Hookshot. The [advanced docs](https://github.com/element-hq/ess-helm/blob/main/README.md#setting-up-the-stack) explain how to setup these services inside of ESS. 

#### Testing

You can run the following command locally (before deployment to a VPS) to perform a dry run of building the helm chart. 

```bash
helm template --namespace "ess" ess oci://ghcr.io/element-hq/ess-helm/matrix-stack \
  -f hostnames.yaml \
  -f tls.yaml \
  -f auth.yaml \
  -f mrtc.yaml \
  --debug
```

##### To setup the default demo files

```bash
cd setup-values
helm upgrade --install --namespace "ess" ess oci://ghcr.io/element-hq/ess-helm/matrix-stack -f hostnames.yaml  -f tls.yaml -f auth.yaml -f mrtc.yaml --wait
cd -
```
Make a `.env` file (copying `.sample.env`) and then run `provision-users.sh` in thr terminal to create your users for dev testing.

```bash
cp .sample.env ./.env
```

Create secure passwords via `openssl rand -base64 12`

##### Matrix RTC local setup

The following values should be used to test Matrix RTC locally.

```yml
matrixRTC:
  extraEnv:
  - name: LIVEKIT_INSECURE_SKIP_VERIFY_TLS
    value: YES_I_KNOW_WHAT_I_AM_DOING
  hostAliases:
  - hostnames:
    - "{{ $.Values.serverName }}"
    - "{{ $.Values.matrixRTC.ingress.host }}"
    - "{{ $.Values.synapse.ingress.host }}"
    ip: '{{ ( (lookup "v1" "Service" "ingress-nginx" "ingress-nginx-controller") |
      default (dict "spec" (dict "clusterIP" "127.0.0.1")) ).spec.clusterIP }}'
```

##### Matrix Authentication Service without SMTP server

The following values should be used to test Matrix Authentication Service locally without SMTP.

```yml
matrixAuthenticationService:
  image:
    tag: 1.4.0-rc.1
  additional:
    auth.yaml:
      config: |
        account:
          password_registration_enabled: true
          password_change_allowed: true
          registration_token_required: true
          password_registration_email_required: false
```

##### Enable local discovery of users

By default, Synapse only allows users to be searched depending on the rooms they share.

The following values should be used to enable local discovery of all users.

```yml

synapse:
  additional:
    user-directory.yaml:
      config: |
        user_directory:
          enabled: true
          search_all_users: true
          prefer_local_users: true
```

### VPS

For VPS, you should follow the ESS Community README.

### Explaining the install process

#### Use kubectl to watch the pods
```
kubectl get pods -n ess -w
NAME                                                   READY   STATUS      RESTARTS   AGE
```

#### Setup steps

1. The deployment markers run first, and make sure that the state of the installation is compatible with the values passed in the values files. For example, it would prevent disabling MAS once ESS is setup with MAS enabled.
  ```
  ess-deployment-markers-pre-6c75f                       0/1     Completed   0          11m
  ```
1. All the secrets that the chart is able to generate are initialized
  ```
  ess-init-secrets-kdh42                                 0/1     Completed   0          11m
  ```
1. A job runs before the main installation to check that runs basic checks against synapse configuration
  ```
  ess-synapse-check-config-69t7c                         0/1     Completed   0          11m
  ```
1. The main installation runs by setting up a couple of services in parallel.
  1. Postgres is automatically created by default, and hosts all the required databases used within ESS.
  ```
  ess-postgres-0                                         3/3     Running     0          10m
  ```
  1. HAProxy handles internal routing to Synapse and its workers
  ```
  ess-haproxy-7bbc94b855-mt6bj                           1/1     Running     0          10m
  ```
  1. Synapse starts with only a `main` process which should be enough for most simple homeservers.
  ```
  ess-synapse-main-0                                     1/1     Running     0          10m
  ```
  1. Matrix Authentication Service starts.
  ```
  ess-matrix-authentication-service-56597f54c5-fqd9b     1/1     Running     0          10m
  ```
  1. Matrix RTC is made of 2 services : The authorisation service and the SFU. The Authorisation service issues JWT tokens for Matrix users to authenticate against the SFU. The SFU handles the VoIP WebRTC traffic.
  ```
  ess-matrix-rtc-authorisation-service-9ff6d44d5-z7n2n   1/1     Running     0          10m
  ess-matrix-rtc-sfu-5896d47fd4-5dvs2                    1/1     Running     0          10m
  ```
  1. Element Web and Element Admin clients start.
  ```
  ess-element-admin-59b96c7fc8-p2thz                     1/1     Running     0          10m
  ess-element-web-56f99c8889-hszzj                       1/1     Running     0          10m
  ```
  1. Deployment Markers post-hook run to update the markers. Those will prevent you to pass breaking configuration to your ESS deployment.
  ```
  ess-deployment-markers-post-vwb7f                      0/1     Completed   0          10m
  ```

### First actions and checks

#### Create 1 initial admin user

Run the following command, and select "Set the admin status", "Set Password", and then "Create the user".

```
kubectl exec -n ess -it deploy/ess-matrix-authentication-service -- mas-cli manage register-user
```

#### Open the admin UI

Go to `https://<admin ui hostname>` and login with the credentials you just created.

#### Create a new registration token

From the Admin UI, create a new registration token. This can be used to register a new user.

#### Open the web client

Go to  `https://<web client hostname>` and register new users using registration tokens issued before.
