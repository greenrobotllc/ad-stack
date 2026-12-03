# ad-stack (archived)

This repository is no longer used. The script that runs the GreenRobot adserver and the Liberty Ad
Network together on your machine now lives in the adserver repository:

```bash
git clone https://github.com/greenrobotllc/adserver
git clone https://github.com/greenrobotllc/adnetwork
cd adserver && ./scripts/dev-with-network.sh
```

To deploy, run each app on its own, for example with Coolify: see `docs/coolify.md` in
[adserver](https://github.com/greenrobotllc/adserver/blob/master/docs/coolify.md) and
[adnetwork](https://github.com/greenrobotllc/adnetwork/blob/master/docs/coolify.md).
