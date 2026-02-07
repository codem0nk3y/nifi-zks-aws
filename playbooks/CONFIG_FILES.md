# NiFi and ZooKeeper configuration files

The `.properties`, `.xml`, `.service`, `.json`, and `myid` files used for installation and maintenance are **in the Ansible roles**, not in the top-level playbook folders (`master/`, `certificates/`, `node_maintenance/`, etc.). Paths below are relative to `playbooks/`.

## ZooKeeper

| Config | Role path | Deployed to (on host) |
|--------|-----------|------------------------|
| **zoo.cfg** | `roles/zookeeper/templates/zoo.cfg.j2` | `/opt/zookeeper/conf/zoo.cfg` |
| **myid** | `roles/zookeeper/templates/myid.j2` | `/opt/zookeeper/data/myid` |
| **log4j.properties** | `roles/zookeeper/templates/zklog4j.properties.j2` | `/opt/zookeeper/conf/log4j.properties` |
| **zookeeper.service** | `roles/zookeeper/files/zookeeper.service` | `/etc/systemd/system/zookeeper.service` |

## NiFi

| Config | Role path | Deployed to (on host) |
|--------|-----------|------------------------|
| **nifi.properties** | `roles/nifi/templates/nifi.properties.j2` | `/opt/nifi/conf/nifi.properties` |
| **authorizers.xml** | `roles/nifi/templates/authorizers.xml.j2` | `/opt/nifi/conf/authorizers.xml` |
| **bootstrap.conf** | `roles/nifi/templates/bootstrap.conf.j2` | `/opt/nifi/conf/bootstrap.conf` |
| **logback.xml** | `roles/nifi/files/logback.xml` | `/opt/nifi/conf/logback.xml` |
| **nifi.service** | `roles/nifi/files/nifi.service` | `/etc/systemd/system/nifi.service` |
| **nifi.timer** | `roles/nifi/files/nifi.timer` | `/etc/systemd/system/nifi.timer` |
| **admin-operate** | `roles/nifi/templates/admin-operate.j2` | `/usr/local/bin/admin-operate` |
| **scale-down** | `roles/nifi/files/scale-down` | `/usr/local/bin/scale-down` |

State-management ZK connect string is set in `/opt/nifi/conf/state-management.xml` via the NiFi role (lineinfile).

## Common / certificates

| Config | Role path | Purpose |
|--------|-----------|---------|
| **amazon-cloudwatch-agent.json** | `roles/common/templates/amazon-cloudwatch-agent.json` | CloudWatch agent config |
| **cli.properties** | `roles/certificates/templates/cli.properties.j2` | NiFi CLI (toolkit) config |

## Quick reference (file tree)

```
playbooks/roles/
├── common/templates/
│   └── amazon-cloudwatch-agent.json
├── certificates/templates/
│   └── cli.properties.j2
├── zookeeper/
│   ├── files/
│   │   └── zookeeper.service
│   └── templates/
│       ├── myid.j2
│       ├── zklog4j.properties.j2
│       └── zoo.cfg.j2
└── nifi/
    ├── files/
    │   ├── logback.xml
    │   ├── nifi.service
    │   ├── nifi.timer
    │   └── scale-down
    └── templates/
        ├── admin-operate.j2
        ├── authorizers.xml.j2
        ├── bootstrap.conf.j2
        └── nifi.properties.j2
```

## Usage

- **Master install:** `master.yml` runs roles `common` → `certificates` → `zookeeper` → `nifi`; all of the above are deployed.
- **Maintenance:** Node/NiFi/ZK maintenance playbooks restart services. For **config or version changes** (upgrades, patching), re-run the **master** SSM association so these files are re-applied from the roles.
