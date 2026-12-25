"""Plays the other program in a drag and drop. `target` accepts a drop; `source FILE WINDOW` makes one."""
import sys, time
from Xlib import X, Xatom, display
from Xlib.protocol import event
d = display.Display(); root = d.screen().root
A = d.intern_atom
def send(to, kind, words):
    to.send_event(event.ClientMessage(window=to, client_type=A(kind), data=(32, words)), event_mask=0); d.flush()
w = root.create_window(20, 560, 200, 150, 0, X.CopyFromParent, override_redirect=1, background_pixel=0x55AA55, event_mask=X.PropertyChangeMask)
end = time.time() + 12
if sys.argv[1] == 'target':
    w.change_property(A('XdndAware'), Xatom.ATOM, 32, [5]); w.map(); d.flush(); src = None
    while time.time() < end:
        if not d.pending_events(): time.sleep(0.02); continue
        e = d.next_event()
        if e.type == X.ClientMessage:
            k = d.get_atom_name(e.client_type); src = d.create_resource_object('window', e.data[1][0])
            if k == 'XdndPosition': send(src, 'XdndStatus', [w.id, 1, 0, 0, A('XdndActionCopy')])
            if k == 'XdndDrop': w.convert_selection(A('XdndSelection'), A('text/uri-list'), A('GOT'), X.CurrentTime); d.flush()
        if e.type == X.SelectionNotify:
            print(w.get_full_property(A('GOT'), X.AnyPropertyType).value.decode().strip(), flush=True)
            send(src, 'XdndFinished', [w.id, 1, A('XdndActionCopy'), 0, 0]); d.sync(); break
else:
    to = d.create_resource_object('window', int(sys.argv[3]))
    w.set_selection_owner(A('XdndSelection'), X.CurrentTime)
    send(to, 'XdndEnter', [w.id, 5 << 24, A('text/uri-list'), 0, 0]); send(to, 'XdndPosition', [w.id, 0, 0, 0, A('XdndActionCopy')])
    while time.time() < end:
        if not d.pending_events(): time.sleep(0.02); continue
        e = d.next_event()
        if e.type == X.ClientMessage and e.client_type == A('XdndStatus'): send(to, 'XdndDrop', [w.id, 0, 0, 0, 0])
        if e.type == X.SelectionRequest:
            e.requestor.change_property(e.property, e.target, 8, ('file://' + sys.argv[2].replace(' ', '%20') + '\r\n').encode())
            e.requestor.send_event(event.SelectionNotify(time=e.time, requestor=e.requestor, selection=e.selection, target=e.target, property=e.property)); d.flush()
        if e.type == X.ClientMessage and e.client_type == A('XdndFinished'): print('accepted' if e.data[1][1] else 'refused'); break
