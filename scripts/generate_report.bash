#!/usr/bin/bash

target_dir="${1:-data}"
latency_limit=500
var="dfgdfg"

if [[ ! -d "$target_dir" ]]; then
    echo "Error: Directory '$target_dir' does not exist" >&2
    exit 1
fi

csv_files=("$target_dir"/*.csv)

if [[ ! -f "${csv_files[0]}" ]]; then
    echo "Error: No csv files in '$target_dir'" >&2
    exit 1
fi

declare -A req_count
declare -A err_count
total_requests=0
total_errors=0
slow_requests=0

for file in "${csv_files[@]}"; do
    while IFS=, read timestamp service status_code latency; do
        
        [[ -z "$service" ]] && continue
        
        (( total_requests++ ))
        (( req_count["$service"]++ ))

        if (( status_code >= 500 && status_code < 600 )); then
            (( total_errors++ ))
            (( err_count["$service"]++ ))
        fi

        if (( latency > latency_limit )); then
            (( slow_requests++ ))
        fi

    done < "$file"
done


cat <<EOF
# Service Health Report
- Total Requests: $total_requests
- Server Errors (5xx): $total_errors
- Slow Requests (>${latency_limit}ms): $slow_requests

## Breakdown by Service
EOF

for service in "${!req_count[@]}"; do
    reqs="${req_count[$service]}"
    errs="${err_count[$service]:-0}" 
    tag=""

    if (( errs > 0 )); then
        tag="[ALERT]"
    else 
        tag="[OK]"
    fi

    echo "- ${service}: $reqs requests ($errs errors) $tag"
done | sort
