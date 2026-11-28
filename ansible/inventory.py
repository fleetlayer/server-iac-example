#!/usr/bin/env python3
"""Dynamic Ansible inventory built from config/network.yaml.

Host names here must match the keys the playbooks target. To add a host: give
it an address in config/network.yaml (networks.main.hosts) and an entry below.
"""
import argparse
import json
import os

import yaml


def get_inventory():
    config_path = os.path.join(os.path.dirname(__file__), '..', 'config', 'network.yaml')
    with open(config_path, 'r') as f:
        config = yaml.safe_load(f)

    hosts = config['networks']['main']['hosts']

    inventory = {
        'proxmox_hosts': {'hosts': ['pve']},
        'k3s_cluster': {'hosts': ['k3s-cluster']},
        'tailscale_exit_node': {'hosts': ['tailscale-exit-node']},
        'promtail_hosts': {'hosts': ['pve', 'agents', 'tailscale-exit-node']},
        '_meta': {
            'hostvars': {
                'pve': {
                    'ansible_host': hosts['proxmox'],
                    'ansible_user': 'root',
                    'ansible_python_interpreter': '/usr/bin/python3',
                },
                'k3s-cluster': {
                    'ansible_host': hosts['k3s'],
                    'ansible_user': 'root',
                },
                'tailscale-exit-node': {
                    'ansible_host': hosts['tailscale_exit_node'],
                    'ansible_user': 'root',
                },
                # The agents VM: ansible/playbooks/agents.yml. Debian's cloud
                # image user, with passwordless sudo.
                'agents': {
                    'ansible_host': hosts['agents'],
                    'ansible_user': 'debian',
                    'ansible_python_interpreter': '/usr/bin/python3',
                },
            }
        },
    }

    # Every host is in "all", so single-host playbooks (hosts: agents) work
    # without self-named groups.
    inventory['all'] = {'hosts': sorted(inventory['_meta']['hostvars'].keys())}
    return inventory


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--list', action='store_true', help='List all hosts')
    parser.add_argument('--host', help='Get variables for a specific host')
    args = parser.parse_args()

    inventory = get_inventory()
    if args.host:
        print(json.dumps(inventory['_meta']['hostvars'].get(args.host, {}), indent=2))
    else:
        print(json.dumps(inventory, indent=2))


if __name__ == '__main__':
    main()
