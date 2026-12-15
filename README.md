![banner](https://raw.githubusercontent.com/11notes/static/refs/heads/master/img/banner/README.png)

# RALLLY
![size](https://img.shields.io/badge/image_size-473MB-green?color=%2338ad2d)![5px](https://raw.githubusercontent.com/11notes/static/refs/heads/master/img/markdown/transparent5x2px.png)![pulls](https://img.shields.io/docker/pulls/11notes/rallly?color=2b75d6)![5px](https://raw.githubusercontent.com/11notes/static/refs/heads/master/img/markdown/transparent5x2px.png)[<img src="https://img.shields.io/github/issues/11notes/docker-rallly?color=7842f5">](https://github.com/11notes/docker-rallly/issues)![5px](https://raw.githubusercontent.com/11notes/static/refs/heads/master/img/markdown/transparent5x2px.png)![swiss_made](https://img.shields.io/badge/Swiss_Made-FFFFFF?labelColor=FF0000&logo=data:image/svg%2bxml;base64,PHN2ZyB2ZXJzaW9uPSIxIiB3aWR0aD0iNTEyIiBoZWlnaHQ9IjUxMiIgdmlld0JveD0iMCAwIDMyIDMyIiB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciPgogIDxyZWN0IHdpZHRoPSIzMiIgaGVpZ2h0PSIzMiIgZmlsbD0idHJhbnNwYXJlbnQiLz4KICA8cGF0aCBkPSJtMTMgNmg2djdoN3Y2aC03djdoLTZ2LTdoLTd2LTZoN3oiIGZpbGw9IiNmZmYiLz4KPC9zdmc+)

run rallly rootless and distroless.

# INTRODUCTION 📢

[rallly](https://github.com/lukevella/rallly) (created by [lukevella](https://github.com/lukevella)) can Schedule group meetings, without the back-and-forth

![UI](https://github.com/11notes/docker-rallly/blob/master/img/UI.png?raw=true)

# SYNOPSIS 📖
**What can I do with this?** This image will run Rallly [rootless](https://github.com/11notes/RTFM/blob/main/linux/container/image/rootless.md) and [distroless](https://github.com/11notes/RTFM/blob/main/linux/container/image/distroless.md) for more security and convenience. This image accepts any valid license key and unlocks all Enterprise features by default. Use ```RLYV4-TEST-TEST-TEST-TEST-001F9``` as valid Enterprise license key. You can also [buy](https://support.rallly.co/self-hosting/licensing) a license key for 49 USD or 499 USD to support the author (not me!!!) directly.

![LICENSE](https://github.com/11notes/docker-rallly/blob/master/img/license.png?raw=true)

# UNIQUE VALUE PROPOSITION 💶
**Why should I run this image and not the other image(s) that already exist?** Good question! Because ...

> [!IMPORTANT]
>* ... this image runs [rootless](https://github.com/11notes/RTFM/blob/main/linux/container/image/rootless.md) as 1000:1000
>* ... this image has no shell since it is [distroless](https://github.com/11notes/RTFM/blob/main/linux/container/image/distroless.md)
>* ... this image is auto updated to the latest version via CI/CD
>* ... this image has a health check
>* ... this image runs read-only
>* ... this image is automatically scanned for CVEs before and after publishing
>* ... this image is tries to auto fix all fixable CVEs during build time
>* ... this image is created via a secure and pinned CI/CD process
>* ... this image is very small

If you value security, simplicity and optimizations to the extreme, then this image might be for you.

# COMPARISON 🏁
Below you find a comparison between this image and the most used or original one.

| **image** | **size on disk** | **init default as** | **[distroless](https://github.com/11notes/RTFM/blob/main/linux/container/image/distroless.md)** | supported architectures | total fixable CVEs<sup>*</sup> (critical/high/medium)
| ---: | ---: | :---: | :---: | :---: | :--- |
| 11notes/rallly | 473MB | 1000:1000 | ✅ | amd64, arm64 | 0/0/0 |
| lukevella/rallly | 1029MB | 100:101 | ❌ | amd64, arm64 | 1/56/17 |

<sup>*</sup> *The numbers show the total amount of CVEs present in the image that would have a fix available but the fix was not applied. Not every CVE is dangerous for the end user of this image.*

# COMPOSE ✂️
```yaml
name: "poll"

x-lockdown: &lockdown
  # prevents write access to the image itself
  read_only: true
  # prevents any process within the container to gain more privileges
  security_opt:
    - "no-new-privileges=true"

services:
  rallly:
    depends_on:
      postgres:
        condition: "service_healthy"
        restart: true
    image: "11notes/rallly:4.18.0"
    <<: *lockdown
    environment:
      TZ: "Europe/Zurich"
      DATABASE_URL: "postgres://postgres:${POSTGRES_PASSWORD}@postgres:5432/postgres"
      INITIAL_ADMIN_EMAIL: "${RALLLY_ADMIN_EMAIL}"
      NEXT_PUBLIC_BASE_URL: "https://${RALLLY_FQDN}"
      SUPPORT_EMAIL: "${RALLLY_SMTP_FROM}"
      SECRET_PASSWORD: "${RALLLY_SECRET}"
      OIDC_NAME: "${RALLLY_OIDC_NAME}"
      OIDC_DISCOVERY_URL: "${RALLLY_OIDC_DISCOVERY_URL}"
      OIDC_CLIENT_ID: "${RALLLY_OIDC_CLIENT_ID}"
      OIDC_CLIENT_SECRET: "${RALLLY_OIDC_CLIENT_SECRET}"
      S3_SECRET_ACCESS_KEY: "${MINIO_ROOT_PASSWORD}"
      S3_ALLOW_SELF_SIGNED: "true"
    ports:
      - "3000:3000/tcp"
    networks:
      frontend:
      backend:
    tmpfs:
      - "/opt/rallly/apps/web/.next/cache:uid=1000,gid=1000"
    restart: "always"

  postgres:
    # for more information about this image checkout:
    # https://github.com/11notes/docker-postgres
    image: "11notes/postgres:18"
    <<: *lockdown
    environment:
      TZ: "Europe/Zurich"
      POSTGRES_PASSWORD: "${POSTGRES_PASSWORD}"
      POSTGRES_BACKUP_SCHEDULE: "0 3 * * *"
    volumes:
      - "postgres.etc:/postgres/etc"
      - "postgres.var:/postgres/var"
      - "postgres.backup:/postgres/backup"
    tmpfs:
      - "/postgres/run:uid=1000,gid=1000"
      - "/postgres/log:uid=1000,gid=1000"
    networks:
      backend:
    restart: "always"

  minio:
    # for more information about this image checkout:
    # https://github.com/11notes/docker-minio
    image: "11notes/minio:2025.10.15"
    hostname: "minio"
    <<: *lockdown
    environment:
      TZ: "Europe/Zurich"
      MINIO_ROOT_PASSWORD: "${MINIO_ROOT_PASSWORD}"
    command: "/mnt"
    ports:
      - "3000:9001/tcp"
      - "9000:9000/tcp"
    volumes:
      - "minio.var:/mnt"
    networks:
      backend:
    restart: "always"

  mc:
    # for more information about this image checkout:
    # https://github.com/11notes/docker-mc
    depends_on:
      minio:
        condition: "service_healthy"
        restart: true
    image: "11notes/mc:2025.08.13"
    <<: *lockdown
    environment:
      TZ: "Europe/Zurich"
      MC_MINIO_URL: "https://minio:9000"
      MC_MINIO_ROOT_PASSWORD: "${MINIO_ROOT_PASSWORD}"
      MC_INSECURE: true
    command:
      - mb --ignore-existing minio/rallly
    volumes:
      - "mc.etc:/mc/etc"
    networks:
      backend:
    restart: "no"

volumes:
  postgres.etc:
  postgres.var:
  postgres.backup:
  minio.var:
  mc.etc:

networks:
  frontend:
  backend:
    internal: true
```
To find out how you can change the default UID/GID of this container image, consult the [RTFM](https://github.com/11notes/RTFM/blob/main/linux/container/image/11notes/how-to.changeUIDGID.md#change-uidgid-the-correct-way).

# DEFAULT SETTINGS 🗃️
| Parameter | Value | Description |
| --- | --- | --- |
| `user` | docker | user name |
| `uid` | 1000 | [user identifier](https://en.wikipedia.org/wiki/User_identifier) |
| `gid` | 1000 | [group identifier](https://en.wikipedia.org/wiki/Group_identifier) |
| `home` | /rallly | home directory of user docker |

# ENVIRONMENT 📝
| Parameter | Value | Default |
| --- | --- | --- |
| `TZ` | [Time Zone](https://en.wikipedia.org/wiki/List_of_tz_database_time_zones) | |
| `DEBUG` | Will activate debug option for container image and app (if available) | |

# MAIN TAGS 🏷️
These are the main tags for the image. There is also a tag for each commit and its shorthand sha256 value.

* [4.18.0](https://hub.docker.com/r/11notes/rallly/tags?name=4.18.0)

### There is no latest tag, what am I supposed to do about updates?
It is my opinion that the ```:latest``` tag is a bad habbit and should not be used at all. Many developers introduce **breaking changes** in new releases. This would messed up everything for people who use ```:latest```. If you don’t want to change the tag to the latest [semver](https://semver.org/), simply use the short versions of [semver](https://semver.org/). Instead of using ```:4.18.0``` you can use ```:4``` or ```:4.18```. Since on each new version these tags are updated to the latest version of the software, using them is identical to using ```:latest``` but at least fixed to a major or minor version. Which in theory should not introduce breaking changes.

If you still insist on having the bleeding edge release of this app, simply use the ```:rolling``` tag, but be warned! You will get the latest version of the app instantly, regardless of breaking changes or security issues or what so ever. You do this at your own risk!

# REGISTRIES ☁️
```
docker pull 11notes/rallly:4.18.0
docker pull ghcr.io/11notes/rallly:4.18.0
docker pull quay.io/11notes/rallly:4.18.0
```

# SOURCE 💾
* [11notes/rallly](https://github.com/11notes/docker-rallly)

# PARENT IMAGE 🏛️
> [!IMPORTANT]
>This image is not based on another image but uses [scratch](https://hub.docker.com/_/scratch) as the starting layer.
>The image consists of the following distroless layers that were added:
>* [11notes/distroless:localhealth](https://github.com/11notes/docker-distroless/blob/master/localhealth.dockerfile) - app to execute HTTP requests only on 127.0.0.1
>* [11notes/distroless:node](https://github.com/11notes/docker-distroless/blob/master/node.dockerfile) - runtime for javascript applications

# BUILT WITH 🧰
* [lukevella/rallly](https://github.com/lukevella/rallly)

# GENERAL TIPS 📌
> [!TIP]
>* Use a reverse proxy like Traefik, Nginx, HAproxy to terminate TLS and to protect your endpoints
>* Use Let’s Encrypt DNS-01 challenge to obtain valid SSL certificates for your services

# ElevenNotes™️
This image is provided to you at your own risk. Always make backups before updating an image to a different version. Check the [releases](https://github.com/11notes/docker-rallly/releases) for breaking changes. If you have any problems with using this image simply raise an [issue](https://github.com/11notes/docker-rallly/issues), thanks. If you have a question or inputs please create a new [discussion](https://github.com/11notes/docker-rallly/discussions) instead of an issue. You can find all my other repositories on [github](https://github.com/11notes?tab=repositories).

*created 15.12.2026, 15:14:05 (CET)*