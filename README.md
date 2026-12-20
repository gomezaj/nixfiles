# Nixfiles

This repo contains the Nix configurations for my PC and MacBook Pro. It was
set up following the dendritic pattern. The following are good references for
learning about the dendritic pattern:

- [Vimjoyer](https://youtu.be/-TRbzkw6Hjs?si=siag0txOXPpXdlM6)
    - Youtube video that got my initial setup off the ground
- [mightyiam](https://github.com/mightyiam/infra)
    - Repo I tried to model my current repo after
- [vic](https://dendrix.denful.dev/Dendritic.html)
    - Small post talking about the dendritic pattern and how it works 

## Private SSH hosts

`modules/ssh.nix` only manages hosts that are safe to publish. Private hosts go
in `~/.ssh/config.local`, which is not managed by this repo and is included at
the top of the generated `~/.ssh/config`. Each machine needs its own copy, along
with the matching key in `~/.ssh/`.

| Host            | User    | Port | Key                  |
| --------------- | ------- | ---- | -------------------- |
| VPS             | `jorge` | 22   | `~/.ssh/ionos_vps`   |
| Forgejo         | `git`   | 222  | `~/.ssh/forgejo`     |

```
Host <hostname>
  User <user>
  Port <port>
  IdentityFile <key>
  IdentitiesOnly yes
```
