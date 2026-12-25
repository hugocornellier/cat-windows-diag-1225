# Repeats what the failed run saw: the real test command killed in its GPU part
# the way scripts/test_repeat.py does it, then the same command run in full.
import json, os, random, re, shutil, subprocess, sys, time
lib = sys.argv[1]; tmp = os.environ['RUNNER_TEMP']
exe = shutil.which('flutter')
def start(tag):
    rep = os.path.join(tmp, tag + '.json')
    if os.path.exists(rep): os.remove(rep)
    out = open(os.path.join(tmp, tag + '.txt'), 'w')
    p = subprocess.Popen([exe, 'test', 'integration_test/environment_release_test.dart', '-d', 'windows',
        '--timeout', '600s', '--file-reporter', 'json:' + rep], stdout=out, stderr=subprocess.STDOUT,
        creationflags=subprocess.CREATE_NEW_PROCESS_GROUP)
    return p, rep, out.name
def text(f):
    try: return open(f, encoding='utf-8', errors='replace').read()
    except OSError: return ''
def procs():
    r = subprocess.run(['pwsh', '-NoProfile', '-Command',
        "Get-Process flutter_litert_example,dart,dartvm,dartaotruntime -ErrorAction Ignore | % { \"$($_.ProcessName):$($_.Id):$($_.StartTime.ToString('HH:mm:ss'))\" }"],
        capture_output=True, text=True)
    return ' '.join(r.stdout.split())
end = time.time() + 45 * 60; n = bad = left = 0
while n < 25 and time.time() < end:
    n += 1
    p, rep, out = start('cut')
    while p.poll() is None and 'end (gpu)' not in text(rep): time.sleep(0.1)
    wait = random.uniform(0, 15); time.sleep(wait)
    done = p.poll() is not None
    subprocess.run(['taskkill', '/F', '/T', '/PID', str(p.pid)], capture_output=True)
    after = procs(); left += 'flutter_litert_example' in after
    p, rep, out = start('full')
    try: rc = p.wait(timeout=1200)
    except subprocess.TimeoutExpired:
        subprocess.run(['taskkill', '/F', '/T', '/PID', str(p.pid)], capture_output=True); rc = 'timeout'
    t = text(rep); err = re.findall(r'"testID":(\d+),"result":"(?:error|failure)"', t)
    ok = rc == 0 and not err; bad += not ok
    print('ROUND %s %d %s rc=%s cut_after=%.1fs cut_was_done=%s left_after_kill=[%s] errors=%s' % (lib, n, 'ok' if ok else 'BAD', rc, wait, done, after, err), flush=True)
    if not ok:
        print(text(out)[-4000:], flush=True); print(t[-1500:], flush=True); print('NOW', procs(), flush=True)
print('TOTAL %s bad %d of %d, app left running after the kill %d times' % (lib, bad, n, left))
