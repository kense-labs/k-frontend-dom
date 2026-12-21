namespace frontend_dom;
import std;
import net;
import json;
import .internal.wire;
import .internal.val;
root struct Document { fd: i64 = 0, serial: i64 = 0, root_id: i64 = 0, binding: Binding = Binding { .. }, }
struct Binding { node: i64 = 0, epoch: i64 = 0, listening: bool = false, pending: bool = false, }
inline fn dom_diagnostic(rc: i64) -> const u8[:] {
    if rc == -1 { return "transport failed"; } if rc == -2 { return "browser refused"; } if rc == -3 { return "stale element"; } if rc == 0 { return "not found"; } return "ok";
}
inline fn close(d: Document&) { if d.fd > 0 { net::close(d.fd); } d.fd = 0; d.root_id = 0; detach(d.binding); }
fn request(d: Document&, method: const u8[:], params: const u8[:], p: val::Pool&) -> i64 {
    if d.fd <= 0 || d.serial >= 2147483647 { return -1; } d.serial += 1;
    let msg = str("{\"id\":", d.serial, ",\"method\":\"", method, "\",\"params\":", params, "}");
    if !wire::send(d.fd, msg) { return -1; }
    for i in 64 {
        var body = str(""); if !wire::read_frame(d.fd, body) { return -1; }
        let id, err = val::parse_json(p, body); if err.len > 0 || id < 0 { return -1; }
        if val::obj_get_int(p, id, "id", -1) != d.serial {
            let name = val::obj_get_str(p, id, "method");
            let obj = val::obj_get(p, id, "params");
            if name == "DOM.documentUpdated" { detach(d.binding); d.root_id = 0; }
            if d.binding.listening && obj >= 0 && val::obj_get_int(p, obj, "nodeId", 0) == d.binding.node {
                if name == "DOM.attributeModified" || name == "DOM.attributeRemoved" { queue(d.binding, d.binding.epoch); }
                if name == "DOM.childNodeRemoved" { detach(d.binding); }
            }
            continue; }
        let result = val::obj_get(p, id, "result"); if result < 0 { return -2; } return result;
    }
    return -1;
}
fn connect(d: Document&, port: i64) -> bool {
    if d.fd != 0 { return false; }
    let sock = wire::connect_page(port); if sock <= 0 { return false; } d.fd = sock;
    var p = val::Pool { .. }; if request(d, "DOM.enable", "{}", p) < 0 { close(d); return false; } let reply = request(d, "DOM.getDocument", "{\"depth\":1}", p);
    if reply >= 0 { let node = val::obj_get(p, reply, "root"); if node >= 0 { d.root_id = val::obj_get_int(p, node, "nodeId", 0); } }
    if d.root_id <= 0 { close(d); return false; } return true;
}
fn query_element(d: Document&, selector: const u8[:]) -> i64 {
    var quoted = str(""); json::format_string(quoted, selector);
    let params = str("{\"nodeId\":", d.root_id, ",\"selector\":", quoted, "}");
    var p = val::Pool { .. }; let reply = request(d, "DOM.querySelector", params, p);
    if reply < 0 { return reply; } return val::obj_get_int(p, reply, "nodeId", -2);
}
fn replace(d: Document&, node: i64, html: const u8[:]) -> bool {
    var quoted = str(""); json::format_string(quoted, html); var p = val::Pool { .. };
    return request(d, "DOM.setOuterHTML", str("{\"nodeId\":", node, ",\"outerHTML\":", quoted, "}"), p) >= 0;
}
fn inspect(d: Document&, node: i64, out: u8[>..]&) -> bool {
    var p = val::Pool { .. }; let result = request(d, "DOM.getOuterHTML", str("{\"nodeId\":", node, "}"), p);
    if result < 0 { return false; } out.append(val::obj_get_str(p, result, "outerHTML")); return true;
}
fn type_text(d: Document&, node: i64, text: const u8[:]) -> bool {
    var p = val::Pool { .. }; if request(d, "DOM.focus", str("{\"nodeId\":", node, "}"), p) < 0 { return false; }
    var quoted = str(""); json::format_string(quoted, text); return request(d, "Input.insertText", str("{\"text\":", quoted, "}"), p) >= 0;
}
inline fn listen(b: Binding&, node: i64) -> i64 {
    if node <= 0 || b.node != 0 || b.epoch == 9223372036854775807 { return -3; }
    b.node = node; b.epoch += 1; b.listening = true; return b.epoch;
}
inline fn queue(b: Binding&, ticket: i64) -> bool {
    if !b.listening || b.epoch != ticket { return false; } b.pending = true; return true;
}
inline fn take(b: Binding&, ticket: i64) -> bool {
    if !b.listening || ticket != b.epoch || !b.pending { return false; } b.pending = false; return true;
}
fn detach(b: Binding&) { b.listening = false; b.node = 0; b.pending = false; }
fn unmount(d: Document&, ticket: i64) -> i64 { let b = d.binding;
    if b.node <= 0 || b.epoch != ticket { return -3; }
    var p = val::Pool { .. }; let rc = request(d, "DOM.removeNode", str("{\"nodeId\":", b.node, "}"), p);
    if rc < 0 { return rc; } detach(d.binding); return 1;
}

fn set_attribute(d: Document&, node: i64, name: const u8[:], value: const u8[:]) -> bool {
    var key = str(""); var text = str(""); json::format_string(key, name); json::format_string(text, value);
    var p = val::Pool { .. };
    return request(d, "DOM.setAttributeValue", str("{\"nodeId\":", node, ",\"name\":", key, ",\"value\":", text, "}"), p) >= 0;
}
