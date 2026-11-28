# WheelLab in k3s

The lab cluster (k3s1, k3s2, k3s3) runs WheelLab beside the other apps: one image with the API and the web app
(the `Dockerfile` at the root), port **8200** on every node. No database, no passwords, no user data -- the
tickets stay in the browser.

| | |
|---|---|
| Image | `localhost/wheellab/wheellab:<commit>` (built on forms1 with Docker, imported into every node) |
| Pods | 1: a built system is kept in the server's memory for the pages of its lines (`/api/lines?id=`) |
| Address | `http://192.168.178.211:8200` (also .212, .213) |

## 1. The repo on forms1 (once, as chris)

The repository is public: no key needed.

```bash
cd ~ && git clone https://github.com/ckokolog-ship-it/WheelLab.git wheellab
```

## 2. The image to the nodes (forms1, as chris)

```bash
cd ~/wheellab && git pull
sudo ./k3s/ship.sh
```

The first build downloads npm and Maven packages (some minutes). At the end it prints the command for k3s1,
with the tag.

## 3. Into the cluster (k3s1, as chris)

```bash
sudo ~/wheellab-k3s/deploy.sh <tag>
```

Then open `http://192.168.178.211:8200`.

## 4. Day to day (k3s1)

```bash
sudo ~/wheellab-k3s/deploy.sh --status
sudo ~/wheellab-k3s/deploy.sh --undo          # back to the version before
sudo k3s kubectl -n wheellab logs deploy/wheellab --tail=50
```

A new version: steps 2 and 3 again.

## Without k3s

```bash
docker build -t wheellab .
docker run --rm -p 8200:8200 wheellab
```
