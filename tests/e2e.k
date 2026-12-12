import std;
import frontend_dom from "..";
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
    assert(success); print("E2E OK");
}
