#!/bin/bash

# Email configuration
EMAIL="admin@example.com"
SUBJECT_PREFIX="[Server Alert]"

# System thresholds
CPU_LIMIT=80
RAM_LIMIT=80
DISK_LIMIT=90

# Process monitoring configuration
PROCESSES=("nginx" "mysql")
PROC_CPU_THRESHOLD=80
PROC_MEM_THRESHOLD=70

# Email function
send_email() {
    local subject="$1"
    local message="$2"
    echo "$message" | mail -s "$SUBJECT_PREFIX $subject" "$EMAIL"
}

# System monitoring
cpu_usage=$(top -bn1 | grep "Cpu(s)" | awk '{print $2}' | cut -d'%' -f1)
ram_usage=$(free | grep Mem | awk '{printf "%.0f", $3/$2 * 100.0}')
disk_usage=$(df / | tail -1 | awk '{print $5}' | cut -d'%' -f1)

[ "${cpu_usage%.*}" -gt "$CPU_LIMIT" ] && send_email "High CPU" "CPU usage: ${cpu_usage}%"
[ "$ram_usage" -gt "$RAM_LIMIT" ] && send_email "High RAM" "RAM usage: ${ram_usage}%"
[ "$disk_usage" -gt "$DISK_LIMIT" ] && send_email "High Disk" "Disk usage: ${disk_usage}%"

# Process monitoring
check_process() {
    local process_name=$1
    local pid=$(pgrep -x "$process_name")
    
    if [ -z "$pid" ]; then
        send_email "Process Down" "$process_name is not running"
        return
    fi
    
    local stats=$(ps -p $pid -o %cpu,%mem --no-headers 2>/dev/null)
    if [ -n "$stats" ]; then
        local cpu=$(echo $stats | awk '{print $1}' | cut -d. -f1)
        local mem=$(echo $stats | awk '{print $2}' | cut -d. -f1)
        
        [ "$cpu" -gt "$PROC_CPU_THRESHOLD" ] && send_email "Process High CPU" "$process_name CPU: ${cpu}%"
        [ "$mem" -gt "$PROC_MEM_THRESHOLD" ] && send_email "Process High Memory" "$process_name Memory: ${mem}%"
    fi
}

for process in "${PROCESSES[@]}"; do
    check_process "$process"
done