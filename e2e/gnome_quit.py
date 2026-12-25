# Quitting while an area is being picked. Best run with an --asan build.
app = start([BIN], "bloodshot.log"); time.sleep(1.5)
run("grab/area"); time.sleep(1); run("quit"); until(lambda: app.poll() is not None, 20)
ok(app.poll() == 0, "quitting with the picker open leaves nothing behind", (app.poll(), open(f"{T}/bloodshot.log").read()[-3000:]))
