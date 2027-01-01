# storageC — MinIO Object Storage (CT 146 — 192.168.200.46)

Object Storage S3-kompatibël me **Versioning aktiv** dhe **Presigned URLs** përmes `https://storage.klubet.harryfultz.local` (`gatewayC`).

## Konfigurimi & Ngritja

```bash
cp .env.example .env
# Plotesoni MINIO_ROOT_*, CLUBC_S3_*, BACKUP_S3_* (rekomandohet tag release specifik ne prodhim)
chmod +x init/init-minio.sh
docker compose up -d
```

- Bucket-et e krijuara automatikisht (private + Versioning ON): `club-materials`, `student-projects`.
- Përdorues least-privilege: `clubc-app-policy` (për `clubC`) dhe `backupc-readonly-policy` (pa `Put`/`Delete`, për `backupC`).
- Console Admin `:9001` është e lidhur te `127.0.0.1` si parazgjedhje (akses via SSH tunnel ose Admin IP).
- **Imazhet Docker (`2026-12-29`):** Meqë `minio/minio` dhe `minio/mc` u hoqën nga Docker Hub, përdoret mirror-i drop-in compatible `pgsty/minio:latest` dhe `pgsty/mc:latest` (të konfigurueshme përmes `MINIO_IMAGE` dhe `MINIO_MC_IMAGE` në `.env`). *Shënim:* Pigsty e ka riemërtuar `pgsty/minio` në `pgsty/silo`; nëse `pgsty/minio:latest` nuk gjendet ose `mc ready local` mungon në imazh, fiksoni `MINIO_IMAGE=pgsty/silo:latest` dhe verifikoni healthcheck-un në CT 146.
