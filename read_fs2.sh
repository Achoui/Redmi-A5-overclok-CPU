#!/system/bin/sh
echo "cabecera: $(grep -m1 '^Flags' /data/local/tmp/fs.txt)"
awk -F, '
/^[0-9]+,/ && NF>20 {
  n++
  layout=(($9-$8)/1000000)
  draw=(($13-$9)/1000000)
  issue=(($16-$13)/1000000)
  finish=(($17-$16)/1000000)
  total=(($17-$3)/1000000)
  L[n]=layout; D[n]=draw; I[n]=issue; F[n]=finish; T[n]=total
}
END {
  # mediana simple ordenando
  for (i=1;i<=n;i++) { a[i]=L[i]; b[i]=D[i]; c[i]=I[i]; d[i]=F[i]; e[i]=T[i] }
  for (i=1;i<=n;i++) for (j=i+1;j<=n;j++) {
    if (a[i]>a[j]) { t=a[i];a[i]=a[j];a[j]=t }
    if (b[i]>b[j]) { t=b[i];b[i]=b[j];b[j]=t }
    if (c[i]>c[j]) { t=c[i];c[i]=c[j];c[j]=t }
    if (d[i]>d[j]) { t=d[i];d[i]=d[j];d[j]=t }
    if (e[i]>e[j]) { t=e[i];e[i]=e[j];e[j]=t }
  }
  m=int((n+1)/2)
  printf "frames=%d\n", n
  printf "layout/measure  med=%.1f ms\n", a[m]
  printf "draw (UI)       med=%.1f ms\n", b[m]
  printf "issue/sync      med=%.1f ms\n", c[m]
  printf "finish          med=%.1f ms\n", d[m]
  printf "TOTAL frame     med=%.1f ms\n", e[m]
}
' /data/local/tmp/fs.txt
echo "== ultimos 10 frames (layout,draw,issue,finish,total) =="
awk -F, '/^[0-9]+,/ && NF>20 { printf "%.1f %.1f %.1f %.1f %.1f\n", ($9-$8)/1e6, ($13-$9)/1e6, ($16-$13)/1e6, ($17-$16)/1e6, ($17-$3)/1e6 }' /data/local/tmp/fs.txt | tail -10