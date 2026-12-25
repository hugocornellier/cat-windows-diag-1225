import re,subprocess,pathlib
w=subprocess.run(['git','show','HEAD:.github/workflows/ten.yml'],capture_output=True,text=True,check=True).stdout
i=w.index('  integration-windows:\n'); j=w.index('  integration-android:\n'); job=w[i:j]
def r(a,b):
    global job
    assert job.count(a)==1,(a,job.count(a)); job=job.replace(a,b)
r("    name: Integration Windows (${{ matrix.flutter-channel }})\n","    name: ${{ matrix.v.n }}\n")
r("    continue-on-error: ${{ matrix.flutter-channel == 'beta' }}\n","")
r("        flutter-channel: [stable]\n","""        flutter-channel: [stable]
        v:
          - {n: ten-1, f: model_loading_integration_test, m: gpu, rel: '0'}
          - {n: ten-2, f: model_loading_integration_test, m: gpu, rel: '0'}
          - {n: ten-3, f: model_loading_integration_test, m: gpu, rel: '0'}
          - {n: loop-gpu-1, f: diag_loop_test, m: gpu, rel: '0'}
          - {n: loop-gpu-2, f: diag_loop_test, m: gpu, rel: '0'}
          - {n: loop-gpu-release-1, f: diag_loop_test, m: gpu, rel: '1'}
          - {n: loop-gpu-release-2, f: diag_loop_test, m: gpu, rel: '1'}
          - {n: loop-cpu, f: diag_loop_test, m: cpu, rel: '0'}
          - {n: loop-interp, f: diag_loop_test, m: interp, rel: '0'}
""")
r("""      - name: Read the resolved dartcv4 version
""","""      - name: Patch in the diagnostics
        shell: bash
        run: python diag/patch.py "$(cygpath -m "$PUB_CACHE")/hosted/pub.dev" .

      - name: Read the resolved dartcv4 version
""")
k=job.index("      # Windows has the same \"Error waiting for a debug connection\" bug")
job=job[:k]+"""      - name: Run
        working-directory: example
        shell: bash
        env:
          DIAG_MODE: ${{ matrix.v.m }}
          DIAG_RELEASE: ${{ matrix.v.rel }}
          DIAG_N: '150'
        run: |
          export DIAG_LOG="$(cygpath -m "$RUNNER_TEMP")/diag.log"
          powershell -NoProfile -Command 'while ($true) { Get-Process cat_detection_example -ErrorAction SilentlyContinue | ForEach-Object { "{0:HH:mm:ss} privateMB={1:N0} handles={2} threads={3} freeMB={4:N0}" -f (Get-Date), ($_.PrivateMemorySize64/1MB), $_.HandleCount, $_.Threads.Count, ((Get-CimInstance Win32_OperatingSystem).FreeVirtualMemory/1KB) }; Start-Sleep 15 }' > "$RUNNER_TEMP/mem.log" 2>&1 &
          MEM=$!
          flutter test "integration_test/${{ matrix.v.f }}.dart" -d windows 2>&1 | tee "$RUNNER_TEMP/out.log" || true
          kill $MEM || true
          grep -qaE "[1-9][0-9]* tests? passed|All tests passed" "$RUNNER_TEMP/out.log" && ! grep -qaE "[1-9][0-9]* (tests? )?failed" "$RUNNER_TEMP/out.log"

      - name: Upload logs
        if: always()
        uses: actions/upload-artifact@v4
        with:
          name: logs-${{ matrix.v.n }}
          path: |
            ${{ runner.temp }}/diag.log
            ${{ runner.temp }}/mem.log
            ${{ runner.temp }}/out.log
"""
pathlib.Path('.github/workflows/ten.yml').write_text("name: cat empty result diagnosis\non: push\njobs:\n"+job)
