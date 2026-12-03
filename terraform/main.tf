data "keycloak_realm" "master" {
  realm = "master"
}

# The client's key pair. Keycloak only ever gets the certificate.
resource "tls_private_key" "client" {
  algorithm = "RSA"
  rsa_bits  = 2048
}

resource "tls_self_signed_cert" "client" {
  private_key_pem       = tls_private_key.client.private_key_pem
  validity_period_hours = 24 * 365
  allowed_uses          = ["digital_signature"]

  subject {
    common_name = "jwt-demo"
  }
}

resource "local_sensitive_file" "client_key" {
  filename        = "${path.module}/../client-key.pem"
  content         = tls_private_key.client.private_key_pem_pkcs8
  file_permission = "0600"
}

resource "keycloak_openid_client" "jwt_demo" {
  realm_id  = data.keycloak_realm.master.id
  client_id = "jwt-demo"

  access_type              = "CONFIDENTIAL"
  service_accounts_enabled = true # client_credentials grant

  # "Signed JWT" (private_key_jwt) instead of a client secret.
  client_authenticator_type = "client-jwt"

  extra_config = {
    "token.endpoint.auth.signing.alg" = "RS256"
    # Keycloak wants the bare base64, without PEM header, footer or newlines.
    "jwt.credential.certificate" = replace(
      tls_self_signed_cert.client.cert_pem, "/-----[A-Z ]+-----|\\s/", ""
    )
  }
}
