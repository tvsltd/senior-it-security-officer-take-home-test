#!/usr/bin/env python3
"""Customer portal and operations dashboard."""
import datetime, hashlib, hmac, html, http.server, json, os, urllib.error, urllib.parse, urllib.request
import psycopg2

def conf():
    return dict(l.strip().split("=", 1) for l in open("/etc/portal/portal.env") if "=" in l and not l.startswith("#"))
CSS = "<style>body{font:16px system-ui,sans-serif;max-width:44rem;margin:3rem auto;padding:0 1rem;color:#1c2733}h1{font-size:1.5rem}td,th{padding:.3rem 1rem .3rem 0;text-align:left}.bad{color:#a11}</style>"
def page(title, body): return f"<!doctype html><meta charset=utf-8><title>{title}</title>{CSS}<h1>{title}</h1>{body}".encode()

def db(sql, *args):
    c = conf(); con = psycopg2.connect(host=c["DB_HOST"], dbname="customers", user=c["DB_USER"], password=c["DB_PASSWORD"], connect_timeout=5, application_name="portal")
    try:
        with con, con.cursor() as cur: cur.execute(sql, args); return cur.fetchall()
    finally: con.close()

def storage(key):
    """Signed read of one object (AWS signature version 4)."""
    c = conf(); host = urllib.parse.urlparse(c["S3_ENDPOINT"]).netloc; path = f"/{c['S3_BUCKET']}/{key}"
    now = datetime.datetime.now(datetime.timezone.utc); ts, day = now.strftime("%Y%m%dT%H%M%SZ"), now.strftime("%Y%m%d")
    empty = hashlib.sha256(b"").hexdigest(); names = "host;x-amz-content-sha256;x-amz-date"; scope = f"{day}/us-east-1/s3/aws4_request"
    canon = f"GET\n{path}\n\nhost:{host}\nx-amz-content-sha256:{empty}\nx-amz-date:{ts}\n\n{names}\n{empty}"
    k = ("AWS4" + c["S3_SECRET"]).encode()
    for part in (day, "us-east-1", "s3", "aws4_request"): k = hmac.new(k, part.encode(), hashlib.sha256).digest()
    sig = hmac.new(k, f"AWS4-HMAC-SHA256\n{ts}\n{scope}\n{hashlib.sha256(canon.encode()).hexdigest()}".encode(), hashlib.sha256).hexdigest()
    rq = urllib.request.Request(c["S3_ENDPOINT"] + path, headers={"x-amz-date": ts, "x-amz-content-sha256": empty, "User-Agent": "tessaro-dashboard/1.4",
        "Authorization": f"AWS4-HMAC-SHA256 Credential={c['S3_KEY']}/{scope}, SignedHeaders={names}, Signature={sig}"})
    return urllib.request.urlopen(rq, timeout=5).read()

class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        u = urllib.parse.urlparse(self.path); q = urllib.parse.parse_qs(u.query); code = 200
        try:
            if u.path == "/payments":
                cid = int(q.get("customer", ["0"])[0]); r = db("SELECT name FROM customers WHERE customer_id = %s", cid)
                body = page("Your payments", f"<p>Signed in as {html.escape(r[0][0])}. No payments this week.</p>" if r else "<p class=bad>Customer number not found.</p>")
            elif u.path == "/ops":
                t = json.loads(storage("summary/daily-totals.json"))
                body = page("Operations dashboard", f"<p>Customers at last export ({t['date']}): <b>{t['customers']:,}</b></p><table><tr><th>Day<th>New customers" + "".join(f"<tr><td>{d}<td>{n}" for d, n in t["new_by_day"].items()) + "</table>")
            elif u.path == "/health":
                db("SELECT 1"); body = b"ok\n"
            else: body = page("Tessaro Pay", "<p>Customer portal</p><form action=/payments>Customer number <input name=customer size=8> <button>Sign in</button></form><p><a href=/ops>Operations dashboard</a> (staff)</p>")
        except urllib.error.HTTPError as e: code, body = 502, page("Operations dashboard", f"<p class=bad>Cannot read the daily totals. Storage answered: {e.code} {html.escape(e.reason)}</p>")
        except Exception as e: code, body = 503, page("Tessaro Pay", f"<p class=bad>Service unavailable: {html.escape(str(e).splitlines()[0])}</p>")
        self.send_response(code); self.send_header("Content-Type", "text/plain" if u.path == "/health" else "text/html"); self.send_header("Content-Length", str(len(body))); self.end_headers(); self.wfile.write(body)
    def log_message(self, *a): pass
http.server.ThreadingHTTPServer(("127.0.0.1", 8000), H).serve_forever()
