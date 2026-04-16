#!/bin/bash

# Validar argumentos
if [ $# -lt 1 ]; then
    echo "Uso: $0 \"<comando>\" [intervalo_s]"
    exit 1
fi

CMD="$1"
INTERVAL="${2:-2}"

# Lanzar proceso y capturar PID
eval "$CMD" &
PROC_PID=$!

LOGFILE="monitor_${PROC_PID}.log"
DATAFILE="monitor_${PROC_PID}.dat"
PNGFILE="monitor_${PROC_PID}.png"
START_TIME=$(date +%s)

generate_plot() {
    if [ ! -s "$DATAFILE" ]; then
        echo "No hay datos para graficar."
        return
    fi

    gnuplot <<EOF
set terminal png size 1200,700
set output "$PNGFILE"

set title "Monitoreo: $CMD (PID $PROC_PID)"
set xlabel "Tiempo transcurrido (s)"

set ylabel "% CPU"
set y2label "RSS (KB)"
set y2tics
set grid

plot "$DATAFILE" using 1:2 with lines title "% CPU" axes x1y1, \
     "$DATAFILE" using 1:4 with lines title "RSS (KB)" axes x1y2
EOF

    echo "Gráfica generada: $PNGFILE"
}

cleanup() {
    echo
    echo "Interrupción detectada. Enviando SIGTERM a $PROC_PID..."
    kill -SIGTERM "$PROC_PID" 2>/dev/null
    sleep 1
    generate_plot
    exit 0
}

trap cleanup SIGINT

# Monitoreo
while kill -0 "$PROC_PID" 2>/dev/null; do
    TS=$(date "+%Y-%m-%d %H:%M:%S")
    ELAPSED=$(( $(date +%s) - START_TIME ))

    read CPU MEM RSS < <(ps -p "$PROC_PID" -o %cpu,%mem,rss --no-headers)

    echo "$TS $CPU $MEM $RSS" >> "$LOGFILE"
    echo "$ELAPSED $CPU $MEM $RSS" >> "$DATAFILE"

    sleep "$INTERVAL"
done

generate_plot
