#!/bin/sh
set -eu

# ==============================================================================
# init-minio.sh (storageC — MinIO)
# Krijon bucket-et club-materials dhe student-projects (private + Versioning),
# si dhe perdoruesit least-privilege per clubC dhe backupC (read-only).
# Shenim mbi imazhet (ende te patestuara ne CT 146): Pigsty ka riemertuar
# pgsty/minio ne pgsty/silo; verifikoni pull-in dhe binarin mc para prodhimit.
# ==============================================================================

ENDPOINT="${MINIO_ENDPOINT:-http://minio:9000}"
BUCKET_MATERIALS="${MINIO_BUCKET_MATERIALS:-club-materials}"
BUCKET_PROJECTS="${MINIO_BUCKET_PROJECTS:-student-projects}"

echo "[storageC init] Po lidhem me MinIO ne ${ENDPOINT}..."
mc alias set local "$ENDPOINT" "$MINIO_ROOT_USER" "$MINIO_ROOT_PASSWORD" >/dev/null

# Krijo buckets (idempotent) + aktivizo Versioning + mbyll aksesin anonim
for BUCKET in "$BUCKET_MATERIALS" "$BUCKET_PROJECTS"; do
  mc mb --ignore-existing "local/${BUCKET}"
  mc version enable "local/${BUCKET}"
  mc anonymous set none "local/${BUCKET}"
  echo "[storageC init] Bucket '${BUCKET}': private + Versioning aktiv."
done

# Politika per clubC (vetem 2 bucket-et e platformes, pa privilegje admin)
cat > /tmp/clubc-app-policy.json <<EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "s3:GetBucketLocation",
        "s3:ListBucket",
        "s3:ListBucketVersions",
        "s3:GetBucketVersioning"
      ],
      "Resource": [
        "arn:aws:s3:::${BUCKET_MATERIALS}",
        "arn:aws:s3:::${BUCKET_PROJECTS}"
      ]
    },
    {
      "Effect": "Allow",
      "Action": [
        "s3:GetObject",
        "s3:GetObjectVersion",
        "s3:PutObject",
        "s3:DeleteObject",
        "s3:AbortMultipartUpload",
        "s3:ListMultipartUploadParts"
      ],
      "Resource": [
        "arn:aws:s3:::${BUCKET_MATERIALS}/*",
        "arn:aws:s3:::${BUCKET_PROJECTS}/*"
      ]
    }
  ]
}
EOF

# Politika read-only per backupC (zero Put/Delete — mbrojtje ndaj gabimeve/ransomware)
cat > /tmp/backupc-readonly-policy.json <<EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "s3:GetBucketLocation",
        "s3:GetBucketPolicy",
        "s3:ListBucket",
        "s3:ListBucketVersions",
        "s3:GetBucketVersioning"
      ],
      "Resource": [
        "arn:aws:s3:::${BUCKET_MATERIALS}",
        "arn:aws:s3:::${BUCKET_PROJECTS}"
      ]
    },
    {
      "Effect": "Allow",
      "Action": [
        "s3:GetObject",
        "s3:GetObjectVersion"
      ],
      "Resource": [
        "arn:aws:s3:::${BUCKET_MATERIALS}/*",
        "arn:aws:s3:::${BUCKET_PROJECTS}/*"
      ]
    }
  ]
}
EOF

# Krijim/perditesim idempotent i politikave (nuk deshton nese ekzistojne tashme)
if mc admin policy info local clubc-app-policy >/dev/null 2>&1; then
  echo "[storageC init] Politika 'clubc-app-policy' ekziston; po anashkalohet krijimi."
else
  mc admin policy create local clubc-app-policy /tmp/clubc-app-policy.json
fi

if mc admin policy info local backupc-readonly-policy >/dev/null 2>&1; then
  echo "[storageC init] Politika 'backupc-readonly-policy' ekziston; po anashkalohet krijimi."
else
  mc admin policy create local backupc-readonly-policy /tmp/backupc-readonly-policy.json
fi

# Krijim idempotent i perdoruesve least-privilege dhe bashkangjitje e politikave
if mc admin user info local "$CLUBC_S3_ACCESS_KEY" >/dev/null 2>&1; then
  echo "[storageC init] Perdoruesi clubC ekziston; po sigurohet politika."
else
  mc admin user add local "$CLUBC_S3_ACCESS_KEY" "$CLUBC_S3_SECRET_KEY"
fi
mc admin policy attach local clubc-app-policy --user "$CLUBC_S3_ACCESS_KEY" || true

if mc admin user info local "$BACKUP_S3_ACCESS_KEY" >/dev/null 2>&1; then
  echo "[storageC init] Perdoruesi backupC ekziston; po sigurohet politika."
else
  mc admin user add local "$BACKUP_S3_ACCESS_KEY" "$BACKUP_S3_SECRET_KEY"
fi
mc admin policy attach local backupc-readonly-policy --user "$BACKUP_S3_ACCESS_KEY" || true

rm -f /tmp/clubc-app-policy.json /tmp/backupc-readonly-policy.json

echo "[storageC init] Statusi i versioning:"
mc version info "local/${BUCKET_MATERIALS}"
mc version info "local/${BUCKET_PROJECTS}"
echo "[storageC init] Inicializimi perfundoi me sukses."
