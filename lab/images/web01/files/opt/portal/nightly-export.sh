#!/bin/bash
# Copies the customer table to cloud storage and refreshes the dashboard totals.
set -e -a; . /etc/portal/export.env; set +a
d=$(date +%F); f=$(mktemp)
psql "host=$DB_HOST dbname=customers user=export_job application_name=nightly_export" -q -c "COPY (SELECT * FROM customers) TO STDOUT WITH CSV HEADER" > "$f"
aws s3 cp --quiet "$f" "s3://$BUCKET/customers-$d.csv"
python3 - "$f" "$d" > "$f.json" <<'P'
import csv, json, sys
days = {}
for r in csv.DictReader(open(sys.argv[1])): days[r["created_at"][:10]] = days.get(r["created_at"][:10], 0) + 1
print(json.dumps({"date": sys.argv[2], "customers": sum(days.values()), "new_by_day": dict(sorted(days.items())[-14:])}, indent=1))
P
aws s3 cp --quiet "$f.json" "s3://$BUCKET/summary/daily-totals.json"
rm -f "$f" "$f.json"
