#!/usr/bin/env python3
"""Loopback-only preview server; accepts named PNG exports from the local artwork renderer."""
import argparse
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import re
import struct

root = Path(__file__).resolve().parents[2] / 'Assets/Marketing'
output = root / 'Artwork'


class ArtworkHandler(SimpleHTTPRequestHandler):
    def do_POST(self):
        name = self.path.removeprefix('/export/')
        pattern = r'Only(?:Body|Weights)-[a-z]{2,3}(?:-[A-Za-z0-9]{2,8})*-(?:iPhone-(?:6\.9|6\.3)-0[1-7]|Header|Search)\.png'
        if not self.path.startswith('/export/') or not re.fullmatch(pattern, name):
            self.send_error(400)
            return
        length = int(self.headers.get('Content-Length', '0'))
        if not 0 < length < 20_000_000:
            self.send_error(413)
            return
        data = self.rfile.read(length)
        if name.endswith('-Header.png'):
            expected = (3840, 1646)
        elif name.endswith('-Search.png'):
            expected = (1920, 1280)
        elif '-iPhone-6.3-' in name:
            expected = (1206, 2622)
        else:
            expected = (1320, 2868)
        if data[:8] != b'\x89PNG\r\n\x1a\n' or struct.unpack('>II', data[16:24]) != expected:
            self.send_error(400)
            return
        placement = name.removesuffix('.png').split('-')[-1]
        destination = output / 'Creative' if placement in {'Header', 'Search'} else output
        destination.mkdir(parents=True, exist_ok=True)
        (destination / name).write_bytes(data)
        self.send_response(201)
        self.end_headers()
        self.wfile.write(b'saved')


parser = argparse.ArgumentParser()
parser.add_argument('--port', type=int, default=8766)
args = parser.parse_args()
ThreadingHTTPServer(('127.0.0.1', args.port), partial(ArtworkHandler, directory=str(root))).serve_forever()
