import std;
import frontend_dom from "..";
import frontend_dom.internal.val;
import net;
import frontend_dom.internal.wire;
import os;
fn run_test(port: i64) -> bool {
    var d = frontend_dom::Document { .. };
    if !frontend_dom::connect(d, port) { print("connect failed"); return false; }
    defer frontend_dom::close(d);
    let body = frontend_dom::query_element(d, "body"); if body <= 0 { print("body ", body); return false; }
    if !frontend_dom::replace(d, body, "<body><div id=\"item\" contenteditable=\"true\"></div><p id=\"keep\">stay</p></body>") { print("mount failed"); return false; }
    let node = frontend_dom::query_element(d, "#item"); let keep = frontend_dom::query_element(d, "#keep");
    if node <= 0 || keep <= 0 { return false; }
    let ticket = frontend_dom::listen(d.binding, node);
    if !frontend_dom::type_text(d, node, "K语言") || !frontend_dom::set_attribute(d, node, "data-edited", "yes") { print("typing failed"); return false; }
    var data = str(""); if !frontend_dom::inspect(d, node, data) || find(data, "K语言") < 0 || find(data, "data-edited") < 0 || !d.binding.pending { print("text ", data); return false; }
    if frontend_dom::dom_diagnostic(frontend_dom::unmount(d, ticket + 1)) != "stale element" || !d.binding.pending { return false; }
    if frontend_dom::unmount(d, ticket) != 1 || frontend_dom::take(d.binding, ticket) || frontend_dom::queue(d.binding, ticket) { return false; }
    if frontend_dom::query_element(d, "#item") != 0 { return false; }
    var other = str(""); return frontend_dom::inspect(d, keep, other) && other[..] == "<p id=\"keep\">stay</p>";
}
fn main() {
    let av = args();
    if av.len == 3 && av[1] == "--bad-ws" {
        let port, ok = parse_int(av[2]); assert(ok);
        let l = net::listen_tcp("127.0.0.1", port as i32); assert(l > 0); defer net::close(l);
        write_stderr("READY\n");
        let p1 = net::accept(l, 3000); assert(p1 > 0);
        var req1 = str(""); net::read(p1, req1, 1024);
        let list_body = str("[{\"webSocketDebuggerUrl\":\"ws://127.0.0.1:", port, "/devtools/page/1\"}]");
        net::write_all(p1, str("HTTP/1.1 200 OK\r\nContent-Length: ", list_body.len, "\r\n\r\n", list_body));
        net::close(p1);
        let p2 = net::accept(l, 3000); assert(p2 > 0);
        var req2 = str(""); net::read(p2, req2, 1024);
        net::write_all(p2, "HTTP/1.1 400 Bad Request\r\n\r\n");
        net::close(p2);
        return;
    }
    var path = str(""); if !env("K_HEADLESS", path) { path.append("chrome-headless-shell"); }
    let argv = str(path, "\0--remote-debugging-port=0\0--remote-debugging-address=127.0.0.1\0--disable-background-networking\0about:blank\0\0");
    let server = proc_spawn_ex(argv, "", "", true, "", false, true); assert(server > 0);
    var logs = str(""); var success = false;
    for i in 200 {
        let ready = proc_poll(server, 50); if (ready & 2) == 0 { continue; }
        let n = proc_read_err(server, logs, 4096); if n <= 0 { break; }
        let key = "DevTools listening on ws://127.0.0.1:"; let at = find(logs, key);
        if at >= 0 {
            let suffix = logs[at + key.len..]; let end = find(suffix, "/"); if end < 0 { continue; }
            let port, ok = parse_int(suffix[0..end]); if ok { sleep_ms(200); success = run_test(port); } break;
        }
    }
    proc_kill(server, 15); proc_wait(server); proc_close(server);
    assert(success);
    exercise_val_branches();
    // Exercise wire::connect_page HTTP 400 (-6) and frontend_dom::request 64-event exhaustion (-1).
    let wl = net::listen_tcp("127.0.0.1", 0); assert(wl > 0); defer net::close(wl);
    let wp = net::local_port(wl);
    // Use non-blocking/self-peer or quick server for request() 64-event exhaustion:
    let fc = net::connect_tcp("127.0.0.1", wp, 1000); let fp = net::accept(wl, 1000); assert(fc > 0 && fp > 0); defer net::close(fp);
    let ev_frame = "\x81\x11{\"method\":\"noop\"}";
    for j in 64 { assert(net::write_all(fp, ev_frame)); }
    var fdoc = frontend_dom::Document { fd: fc, .. }; var fpool = val::Pool { .. };
    assert(frontend_dom::request(fdoc, "DOM.enable", "{}", fpool) == -1);
    frontend_dom::close(fdoc);
    let probe = net::listen_tcp("127.0.0.1", 0); assert(probe > 0); let bport = net::local_port(probe); net::close(probe);
    let bargv = str("k\0run\0tests/e2e.k\0--\0--bad-ws\0", bport, "\0\0");
    let bsrv = proc_spawn_ex(bargv, "", "", true, "", false, true); assert(bsrv > 0);
    var rdy = str("");
    for t in 200 { if (proc_poll(bsrv, 20) & 2) != 0 { let rn = proc_read_err(bsrv, rdy, 64); if rn > 0 && find(rdy, "READY") >= 0 { break; } } }
    assert(wire::connect_page(bport) == -6);
    proc_wait(bsrv); proc_close(bsrv);
    print("E2E OK");
}
fn exercise_val_branches() {
    var vp = val::Pool { .. };
    let rich = "{\"a\":null,\"b\":true,\"c\":false,\"d\":-7,\"e\":1.5,\"f\":1.0,\"g\":[],\"h\":[1,2],\"i\":{},\"s\":\"\\\"\\\\\\/\\b\\f\\n\\r\\t\\u0041\\u00e9\\u4e2d\\uD83D\\uDE00\"}";
    let rid, rerr = val::parse_json(vp, rich);
    assert(rid >= 0 && rerr.len == 0);
    let bads = ["", "\"", "\"\\", "\"\\x\"", "\"\\u12\"", "\"\\uGGGG\"", "\"\x01\"", "{1}", "{\"a\"1}", "{\"a\":1", "{\"a\":1 2}", "{\"a\":@}", "[1", "[1 2]", "[@]", "-", "@", "1 2"];
    for b in bads { let bid, berr = val::parse_json(vp, b); assert(bid < 0 && berr.len > 0); }
    let dup_id, dup_err = val::parse_json(vp, "{\"a\":1,\"a\":2}"); assert(dup_id >= 0 && dup_err.len == 0);
    let empty_sp = val::intern(vp, ""); assert(empty_sp.len == 0);
    assert(val::as_str(vp, rid).len == 0 && val::as_str(vp, -1).len == 0);
    let harr = val::obj_get(vp, rid, "h");
    assert(val::arr_get(vp, harr, 1) >= 0 && val::arr_get(vp, harr, 99) == -1 && val::arr_get(vp, -1, 0) == -1);
    assert(val::obj_get(vp, -1, "a") == -1);
    assert(val::obj_get_int(vp, rid, "e", 0) == 1 && val::obj_get_int(vp, rid, "a", 77) == 77);
    let sid, serr = val::parse_json(vp, "{\"n\":\"42\",\"bad\":\"x\"}"); assert(sid >= 0 && serr.len == 0);
    assert(val::obj_get_int(vp, sid, "n", 0) == 42 && val::obj_get_int(vp, sid, "bad", 9) == 9);
}
