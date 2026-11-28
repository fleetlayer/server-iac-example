# OAuth clients that let machines join the home tailnet with a tag, each written
# to the infrastructure 1Password vault for whatever reads it. Terraform's own client
# carries tag:infra, and Tailscale only lets it create clients for tags it
# owns, so acl.json lists tag:infra among each tag's owners. It can only
# grant scopes it has itself.

data "onepassword_vault" "infrastructure" {
  name = local.site.onepassword.vault
}

# The agents VM (ansible/roles/agents_vm) joins with its secret as an auth key
resource "tailscale_oauth_client" "agents" {
  description = "Agents VM host"
  scopes      = ["auth_keys"]
  tags        = ["tag:agents"]

  depends_on = [tailscale_acl.main]
}

resource "onepassword_item" "tailscale_agents_oauth" {
  vault    = data.onepassword_vault.infrastructure.uuid
  title    = "tailscale-agents-oauth"
  category = "login"
  username = tailscale_oauth_client.agents.id
  password = tailscale_oauth_client.agents.key
  # Ansible reads client_id/client_secret, like the other tailscale-*-oauth items
  section {
    label = "oauth"
    field {
      label = "client_id"
      type  = "STRING"
      value = tailscale_oauth_client.agents.id
    }
    field {
      label = "client_secret"
      type  = "CONCEALED"
      value = tailscale_oauth_client.agents.key
    }
  }
  note_value = "Managed by terraform/tailscale. Tailscale OAuth client for the agents VM (tag:agents)."
}

# The Tailscale Kubernetes operator in k3s (k3s/apps/tailscale-operator), which
# serves tailnet Ingresses
resource "tailscale_oauth_client" "k8s_operator" {
  description = "k3s Tailscale operator"
  scopes      = ["devices:core", "auth_keys"]
  tags        = ["tag:k8s-operator"]

  depends_on = [tailscale_acl.main]
}

resource "onepassword_item" "tailscale_operator_oauth" {
  vault    = data.onepassword_vault.infrastructure.uuid
  title    = "tailscale-operator-oauth"
  category = "login"
  username = tailscale_oauth_client.k8s_operator.id
  password = tailscale_oauth_client.k8s_operator.key
  # The ExternalSecret in k3s/resources/tailscale-operator-config reads these
  section {
    label = "oauth"
    field {
      label = "client_id"
      type  = "STRING"
      value = tailscale_oauth_client.k8s_operator.id
    }
    field {
      label = "client_secret"
      type  = "CONCEALED"
      value = tailscale_oauth_client.k8s_operator.key
    }
  }
  note_value = "Managed by terraform/tailscale. Tailscale OAuth client for the k3s Tailscale operator (tag:k8s-operator)."
}
