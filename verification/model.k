import std;
import frontend_dom from "..";
fn law(index: i64, expected: bool, actual: bool, post: bool) {
    print(index, " ", if expected { 1 } else { 0 }, " ", if actual { 1 } else { 0 }, " ", if post { 1 } else { 0 });
}
fn main() {
    var k = 0;
    for state in 3 { for queue in 3 { for token in 4 { for node in 4 {
        var b = frontend_dom::Binding { .. }; let first = frontend_dom::listen(b, 11);
        if queue == 1 { assert(frontend_dom::queue(b, first)); }
        if state != 0 { frontend_dom::detach(b); }
        if state == 2 { assert(frontend_dom::listen(b, 12) == 2); }
        if queue == 2 { let ignored = frontend_dom::queue(b, node); }
        let got = frontend_dom::take(b, token);
        let live = if state == 0 { 1 } else { if state == 1 { 0 } else { 2 } };
        let pending = (queue == 1 && state == 0) || (queue == 2 && node == live && live != 0);
        let want = pending && token == live;
        law(k, want, got, b.pending == (pending && !want) && b.listening == (live != 0) && !frontend_dom::take(b, token)); k += 1;
    } } } }
}
