#!/system/bin/sh
echo "== sub-etapas medianas (ms) =="
awk -F, '
/^[0-9]+,/ && NF>20 {
  n++
  a[n]=($14-$13)/1e6     # SyncQueued -> SyncStart
  b[n]=($15-$14)/1e6     # SyncStart -> IssueDrawCommandsStart
  c[n]=($16-$15)/1e6     # Issue -> SwapBuffers
  d[n]=($20-$15)/1e6     # Issue -> GpuCompleted
  e[n]=($21-$16)/1e6     # SwapBuffers -> SwapBuffersCompleted
  f[n]=($22-$16)/1e6     # SwapBuffers -> DisplayPresentTime
  g[n]=($18)/1e6         # DequeueBufferDuration
  h[n]=($19)/1e6         # QueueBufferDuration
}
END {
  for (i=1;i<=n;i++) { A[i]=a[i];B[i]=b[i];C[i]=c[i];D[i]=d[i];E[i]=e[i];F[i]=f[i];G[i]=g[i];H[i]=h[i] }
  for (i=1;i<=n;i++) for (j=i+1;j<=n;j++) {
    if (A[i]>A[j]) { t=A[i];A[i]=A[j];A[j]=t }
    if (B[i]>B[j]) { t=B[i];B[i]=B[j];B[j]=t }
    if (C[i]>C[j]) { t=C[i];C[i]=C[j];C[j]=t }
    if (D[i]>D[j]) { t=D[i];D[i]=D[j];D[j]=t }
    if (E[i]>E[j]) { t=E[i];E[i]=E[j];E[j]=t }
    if (F[i]>F[j]) { t=F[i];F[i]=F[j];F[j]=t }
    if (G[i]>G[j]) { t=G[i];G[i]=G[j];G[j]=t }
    if (H[i]>H[j]) { t=H[i];H[i]=H[j];H[j]=t }
  }
  m=int((n+1)/2)
  printf "frames=%d\n", n
  printf "SyncQueued->SyncStart          med=%.1f\n", A[m]
  printf "SyncStart->IssueDrawCmdsStart  med=%.1f\n", B[m]
  printf "IssueDrawCmds->SwapBuffers     med=%.1f\n", C[m]
  printf "IssueDrawCmds->GpuCompleted    med=%.1f\n", D[m]
  printf "SwapBuffers->SwapCompleted     med=%.1f\n", E[m]
  printf "SwapBuffers->DisplayPresent    med=%.1f\n", F[m]
  printf "DequeueBufferDuration          med=%.1f\n", G[m]
  printf "QueueBufferDuration            med=%.1f\n", H[m]
}
' /data/local/tmp/fs.txt
echo "== una linea cruda =="
grep -m1 '^[0-9]' /data/local/tmp/fs.txt | tail -1
echo "== devfreq devices =="
for d in /sys/class/devfreq/*; do
  n=$(basename $d)
  echo "$n cur=$(cat $d/cur_freq 2>/dev/null) gov=$(cat $d/governor 2>/dev/null) avail=$(cat $d/available_frequencies 2>/dev/null | head -c 120)"
done
echo "== scene-frequency =="
for f in /sys/class/devfreq/scene-frequency/*; do [ -f "$f" ] && echo "$(basename $f)=$(cat $f 2>/dev/null | head -c 80)"; done 2>/dev/null
echo "== mali util =="
cat /sys/kernel/debug/mali0/dvfs_utilization 2>/dev/null
echo "== gpu temp =="
for z in /sys/class/thermal/thermal_zone*; do t=$(cat $z/type 2>/dev/null); case "$t" in *gpu*) echo "$t=$(cat $z/temp)";; esac; done