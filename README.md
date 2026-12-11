# Cloud-1 Ansible

Deploy the Inception WordPress site to one or more Ubuntu 22.04 LTS hosts. Ansible provisions the host firewall, Docker Engine, and the four-service Compose stack. The stack is deployed by three roles in dependency order: `db` (MariaDB and phpMyAdmin), `wordpress`, then `webserver` (the Nginx reverse proxy). Each role installs its own Compose fragment in `/opt/inception` and starts its own services in the shared `inception` Compose project. Nginx serves WordPress at `/` and phpMyAdmin at `/phpmyadmin/`. Only Nginx publishes Docker ports. MariaDB stays on a private Docker network and uses the same database for both applications.

## Configure the deployment

1. On the Ansible controller, install Ansible Core 2.15 or newer and the required collections.

   ```sh
   ansible-galaxy collection install -r requirements.yml
   ```

2. Replace the example address in `inventory/hosts.yml` with the address of each SSH-accessible Ubuntu instance. The SSH user needs sudo. Use `--private-key ~/.ssh/your-key` if your key is outside the defaults. Set the optional `domain` per host if DNS points to that server. Ansible deploys to the hosts in the `web` group in parallel. Allow TCP 22, 80 and 443 in the cloud provider's inbound firewall.

3. Set the WordPress site title and accounts in `group_vars/all/vars.yml`. Use Vault for the four single-line passwords.

   ```sh
   ansible-vault create secrets/local.yml
   ```

   Enter these YAML keys and supply your own values for each.

   ```yaml
   vault_db_root_password: ""
   vault_db_password: ""
   vault_wp_admin_password: ""
   vault_wp_user_password: ""
   ```

   To reuse the team's encrypted values, pass `secrets/vault.yml` and its Vault password instead. MariaDB credentials and WordPress accounts are initialized on the first deployment. For an existing site, keep its database credentials or rotate them in MariaDB and WordPress before updating the Vault values.

## Deploy and verify

```sh
ansible-playbook site.yml --ask-vault-pass -e @secrets/local.yml
```

For unattended runs, replace `--ask-vault-pass` with `--vault-password-file` and the path to your Vault password file.

To redeploy one tier, add `--tags db`, `--tags wordpress` or `--tags webserver`. `--tags app` runs all three. A tier needs the ones before it to be deployed already.

Open `https://<host>/` for the blog and `https://<host>/wp-admin/` for WordPress administration. Open `https://<host>/phpmyadmin/` and log in with `db_user` and `vault_db_password` to see the WordPress database. HTTP redirects to HTTPS. Nginx generates a self-signed TLS certificate for the configured hostname or IP, so clients must explicitly trust it.

On the server, check containers with `sudo docker compose -p inception ps`. Re-run the playbook to check repeatability. After a server reboot, check that the blog, phpMyAdmin, and existing content are still present. Docker starts at boot and Compose preserves WordPress files and MariaDB data in named volumes.

The Inception source contributed the Nginx and WordPress startup routines. The Cloud-1 adaptation uses the official MariaDB and phpMyAdmin images and manages the stack through Ansible.
