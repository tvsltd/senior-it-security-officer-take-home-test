# Forwards two local web ports to the lab: 8443 to the Wazuh dashboard, 8080 to the customer portal.
import asyncio
TARGETS = {8443: ("10.10.10.32", 5601), 8080: ("10.10.30.10", 80)}
async def pump(r, w):
    try:
        while d := await r.read(65536): w.write(d); await w.drain()
    except OSError: pass
    finally: w.close()
def handler(t):
    async def h(r, w):
        try: r2, w2 = await asyncio.open_connection(*t)
        except OSError: w.close(); return
        await asyncio.gather(pump(r, w2), pump(r2, w))
    return h
async def main(): await asyncio.gather(*[(await asyncio.start_server(handler(t), "0.0.0.0", p)).serve_forever() for p, t in TARGETS.items()])
asyncio.run(main())
