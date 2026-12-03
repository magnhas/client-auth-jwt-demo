# Keycloak client authentication with a signed JWT

A client gets an access token from Keycloak using `private_key_jwt`: it signs a short-lived JWT with its private key instead of sending a client secret.

Requires Docker, Terraform and Node 18+.

```sh
docker compose up -d --wait
terraform -chdir=terraform init
terraform -chdir=terraform apply -auto-approve
node demo.mjs
```

Terraform creates a key pair and the `jwt-demo` client in the `master` realm, with the certificate registered. The private key is written to `client-key.pem`.

`demo.mjs` requests a token, then shows that a reused JWT and a JWT signed with another key are both rejected.

`token.sh` does the same login with only bash, `openssl` and `curl`, and prints the token response.

Keycloak keeps its data in memory only. After a restart, run `terraform -chdir=terraform apply -auto-approve` again to recreate the client from the Terraform state, with the same key.

Admin console: <http://localhost:8080> (`admin` / `admin`).

Clean up:

```sh
terraform -chdir=terraform destroy -auto-approve
docker compose down
```

For local use only: Keycloak runs in dev mode over HTTP, and the private key is also stored in the Terraform state. Both the key and the state are gitignored.
