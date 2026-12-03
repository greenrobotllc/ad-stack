# ad-stack: run the GreenRobot adserver and Liberty Ad Network locally

One command starts both apps on your machine, seeded with demo data and **already connected** to each
other, so you can try rewarded ads end to end.

```bash
git clone https://github.com/greenrobotllc/adserver
git clone https://github.com/greenrobotllc/adnetwork
git clone https://github.com/greenrobotllc/ad-stack
./ad-stack/scripts/dev.sh          # fresh demo data each run;  --keep to keep it
```

- Liberty network: http://127.0.0.1:8001 (admin@example.com, advertiser@example.com, publisher@example.com)
- Adserver: http://127.0.0.1:8002/login (admin@example.com)
- Password for every demo account: `password`

The adserver's demo rewarded zone fills from the network first and from a house video second. On the
zone page press *Request a test ad*; the script also prints a URL for the
[LibertyAds SDK](https://github.com/greenrobotllc/liberty-ads-sdk) web demo.

Needs PHP 8.3+, Composer, Node and SQLite. The demo seeders refuse to run unless `APP_ENV=local`.

## Production

Deploy each app on its own, for example with Coolify: see `docs/coolify.md` in
[adserver](https://github.com/greenrobotllc/adserver/blob/master/docs/coolify.md) and
[adnetwork](https://github.com/greenrobotllc/adnetwork/blob/master/docs/coolify.md). An adserver then
connects to any Liberty network with one click (*Liberty Network → Connect*).

## License

MIT (the apps it runs are GPL-3.0).
