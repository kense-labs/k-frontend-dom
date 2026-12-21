namespace wire;
import std;
import os;
import net;
import base64;
import .http_client;
import .val;
inline fn exact(fd: i64, n: i64, b: u8[>..]&) -> bool {
    var left = n; while left > 0 { let got = net::read(fd, b, left); if got <= 0 { return false; } left -= got; } return true;
}
// For a trusted loopback Chromium test process, with one page.
fn connect_page(port: i64) -> i64 {
    if port < 1 || port > 65535 { return -1; }
    let host = str("127.0.0.1:", port); let req = net::connect_tcp("127.0.0.1", port as i32, 3000);
    if req <= 0 { return -1; }
    var body = str(""); if http_client::send(req, host, "/json/list", 65535, 3000, body) != 200 { return -2; }
    var p = val::Pool { .. }; let root, err = val::parse_json(p, body);
    if err.len > 0 || root < 0 || val::arr_len(p, root) != 1 { return -3; }
    let url = val::obj_get_str(p, val::arr_get(p, root, 0), "webSocketDebuggerUrl");
    let prefix = str("ws://", host);
    if !starts_with(url, str(prefix, "/devtools/page/")) || contains(url, 13) || contains(url, 10) { return -4; }
    var nonce: u8[16] = [0; 16]; if !random_bytes(nonce[..]) { return -5; } var key = str(""); base64::encode(key, nonce[..]);
    let hello = str("GET ", url[prefix.len..], " HTTP/1.1\r\nHost: ", host, "\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Key: ", key, "\r\nSec-WebSocket-Version: 13\r\n\r\n");
    let fd = net::connect_tcp("127.0.0.1", port as i32, 3000); if fd <= 0 { return -1; }
    var response = str("");
    if net::set_timeout(fd, 3000, 3000) && net::write_all(fd, hello) {
        while response.len < 4096 && exact(fd, 1, response) {
            if ends_with(response, "\r\n\r\n") { if starts_with(response, "HTTP/1.1 101 ") { return fd; } break; }
        }
    }
    net::close(fd); return -6;
}
fn send(fd: i64, msg: const u8[:]) -> bool {
    if msg.len > 65535 { return false; }
    var mask: u8[4] = [0; 4]; if !random_bytes(mask[..]) { return false; }
    var b = str(""); b.push(129);
    if msg.len < 126 { b.push((128 + msg.len) as u8); } else { b.push(254); b.push((msg.len / 256) as u8); b.push((msg.len % 256) as u8); }
    b.append(mask[..]); for i in msg.len { b.push(msg[i] ^ mask[i % 4]); } return net::write_all(fd, b);
}
fn read_frame(fd: i64, out: u8[>..]&) -> bool {
    var head = str(""); if !exact(fd, 2, head) || head[0] != 129 || head[1] >= 127 { return false; }
    var n: i64 = head[1]; if n == 126 { if !exact(fd, 2, head) { return false; } n = (head[2] as i64) * 256 + head[3]; }
    return exact(fd, n, out);
}
