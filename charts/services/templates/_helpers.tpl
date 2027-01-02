{{- define "app.enabled" -}}
  {{- $scope := index . 0 -}}
  {{- $app := index . 1 -}}
  {{- $appValues := default (dict) (index $scope.Values.applications $app) -}}
  {{- dig "enabled" $scope.Values.enableAllApplicationsByDefault $appValues | ternary "true" "" -}}
{{- end -}}

{{- define "app.private" -}}
  {{- $scope := index . 0 -}}
  {{- $app := index . 1 -}}
  {{- $appValues := default (dict) (index $scope.Values.applications $app) -}}
  {{- $privateDefault := $scope.Values.makeAllApplicationsPrivateByDefault | default false -}}
  {{- dig "private" $privateDefault $appValues | ternary "true" "" -}}
{{- end -}}

{{- define "app.ingressClass" -}}
  {{- $scope := index . 0 -}}
  {{- $app := index . 1 -}}
  {{- if include "app.private" (list $scope $app) -}}
traefik
  {{- else -}}
traefik-public
  {{- end -}}
{{- end -}}

{{- define "app.require" -}}
  {{- $scope := index . 0 -}}
  {{- $thisApp := index . 1 -}}
  {{- $requiredApp := index . 2 -}}
  {{- $requiredAppDisplay := default $requiredApp (index . 3) -}}
  {{- if not (include "app.enabled" (list $scope $requiredApp)) -}}
    {{- fail (printf "%s requires %s to be enabled. Please enable %s in your values.yaml" $thisApp $requiredAppDisplay $requiredAppDisplay) -}}
  {{- end -}}
{{- end -}}

{{- define "metrics.enabled" -}}
  {{- include "app.enabled" (list . "prometheus") -}}
{{- end -}}

{{- define "ldap.base_dn" -}}
  {{- $d := trimSuffix "." (lower .Values.fqdn) -}}
  {{- printf "dc=%s" (join ",dc=" (splitList "." $d)) -}}
{{- end -}}

{{- define "ip.cluster_pod_cidr" -}}
10.42.0.0/16
{{- end -}}

{{- define "ip.cluster_service_cidr" -}}
10.43.0.0/16
{{- end -}}

{{- define "ip.local_ipv4_ranges" -}}
  {{- list "10.0.0.0/8" "172.16.0.0/12" "192.168.0.0/16" | toYaml }}
{{- end -}}

{{- define "ip.tailscale_ipv4_ranges" -}}
  {{- list "100.64.0.0/10" | toYaml }}
{{- end -}}

{{- define "ip.tailscale_ipv6_ranges" -}}
  {{- list "fd7a:115c:a1e0::/48" | toYaml }}
{{- end -}}

{{- define "ip.cloudflare_ip_ranges" -}}
  {{- list
    "173.245.48.0/20"
    "103.21.244.0/22"
    "103.22.200.0/22"
    "103.31.4.0/22"
    "141.101.64.0/18"
    "108.162.192.0/18"
    "190.93.240.0/20"
    "188.114.96.0/20"
    "197.234.240.0/22"
    "198.41.128.0/17"
    "162.158.0.0/15"
    "104.16.0.0/13"
    "104.24.0.0/14"
    "172.64.0.0/13"
    "131.0.72.0/22"
    "2400:cb00::/32"
    "2606:4700::/32"
    "2803:f800::/32"
    "2405:b500::/32"
    "2405:8100::/32"
    "2a06:98c0::/29"
    "2c0f:f248::/32"
    | toYaml }}
{{- end -}}

{{- define "ip.public_proxy_ranges" -}}
  {{- $ranges := include "ip.cloudflare_ip_ranges" . | fromYamlArray -}}
  {{- if .Values.behindTcpProxy -}}
    {{- $proxy := required "publicTcpProxyIp is required when behindTcpProxy is true" .Values.publicTcpProxyIp -}}
    {{- $ranges = concat $ranges (list (printf "%s/32" $proxy)) -}}
  {{- end -}}
  {{- $ranges | toYaml }}
{{- end -}}

{{- define "ip.private_proxy_ranges" -}}
  {{- list (include "ip.cluster_pod_cidr" .) (include "ip.cluster_service_cidr" .) | toYaml }}
{{- end -}}

{{- define "ip.private_proxy_ranges.string" -}}
  {{- include "ip.private_proxy_ranges" . | fromYamlArray | join "," }}
{{- end -}}

{{- define "ip.public_proxy_protocol_ranges" -}}
  {{- $ranges := include "ip.private_proxy_ranges" . | fromYamlArray -}}
  {{- if .Values.behindTcpProxy -}}
    {{- $proxy := required "publicTcpProxyIp is required when behindTcpProxy is true" .Values.publicTcpProxyIp -}}
    {{- $ranges = concat $ranges (list (printf "%s/32" $proxy)) -}}
  {{- end -}}
  {{- $ranges | toYaml }}
{{- end -}}

{{- define "ip.private_proxy_protocol_ranges" -}}
  {{- $ranges := include "ip.private_proxy_ranges" . | fromYamlArray -}}
  {{- if .Values.behindTcpProxy -}}
    {{- $proxy := required "privateTcpProxyIp is required when behindTcpProxy is true" .Values.privateTcpProxyIp -}}
    {{- $ranges = concat $ranges (list (printf "%s/32" $proxy)) -}}
  {{- end -}}
  {{- $ranges | toYaml }}
{{- end -}}

{{- define "ip.private_ranges" -}}
  {{- $localIpv4 := include "ip.local_ipv4_ranges" . | fromYamlArray -}}
  {{- $tailscaleIpv4 := include "ip.tailscale_ipv4_ranges" . | fromYamlArray -}}
  {{- $tailscaleIpv6 := include "ip.tailscale_ipv6_ranges" . | fromYamlArray -}}
  {{- concat $localIpv4 $tailscaleIpv4 $tailscaleIpv6 | toYaml }}
{{- end -}}

{{- define "ip.private_ipv4_ranges" -}}
  {{- $localIpv4 := include "ip.local_ipv4_ranges" . | fromYamlArray -}}
  {{- $tailscaleIpv4 := include "ip.tailscale_ipv4_ranges" . | fromYamlArray -}}
  {{- concat $localIpv4 $tailscaleIpv4 | toYaml }}
{{- end -}}

{{- define "ip.private_ipv6_ranges" -}}
  {{- include "ip.tailscale_ipv6_ranges" . }}
{{- end -}}

{{- define "ha.enabled" -}}
  {{- .Values.highAvailability | ternary "true" "" -}}
{{- end -}}

{{- define "ha.replicas" -}}
  {{- if .Values.highAvailability -}}
3
  {{- else -}}
1
  {{- end -}}
{{- end -}}

{{- define "gpu.device" -}}
  {{- $scope := index . 0 -}}
  {{- $appName := index . 1 -}}
  {{- $gpuVendor := index . 2 -}}
  {{- $gpuCount := 1 -}}
  {{- if gt (len .) 3 -}}
    {{- $gpuCount = index . 3 -}}
  {{- end -}}
  {{- if $gpuVendor -}}
    {{- if eq $gpuVendor "intel" -}}
      {{- if not (include "app.enabled" (list $scope "intel_gpu")) -}}
        {{- fail (printf "Intel GPU is selected for %s but intel_gpu is not enabled" $appName) -}}
      {{- end -}}
      {{- printf "gpu.intel.com/i915: %v" $gpuCount -}}
    {{- else if eq $gpuVendor "intel_xe" -}}
      {{- if not (include "app.enabled" (list $scope "intel_gpu")) -}}
        {{- fail (printf "Intel GPU is selected for %s but intel_gpu is not enabled" $appName) -}}
      {{- end -}}
      {{- printf "gpu.intel.com/xe: %v" $gpuCount -}}
    {{- else if eq $gpuVendor "nvidia" -}}
      {{- if not (include "app.enabled" (list $scope "nvidia_gpu")) -}}
        {{- fail (printf "NVIDIA GPU is selected for %s but nvidia_gpu is not enabled" $appName) -}}
      {{- end -}}
      {{- printf "nvidia.com/gpu: %v" $gpuCount -}}
    {{- else if eq $gpuVendor "amd" -}}
      {{- if not (include "app.enabled" (list $scope "amd_gpu")) -}}
        {{- fail (printf "AMD GPU is selected for %s but amd_gpu is not enabled" $appName) -}}
      {{- end -}}
      {{- printf "amd.com/gpu: %v" $gpuCount -}}
    {{- else -}}
      {{- fail (printf "Unknown GPU vendor '%s' selected for %s" $gpuVendor $appName) -}}
    {{- end -}}
  {{- end -}}
{{- end -}}

{{- define "app.resources.cpu" -}}
  {{- $scope := index . 0 -}}
  {{- $cpu := index . 1 -}}
  {{- if $scope.Values.lowResourceMode -}}
10m
  {{- else -}}
    {{- $cpu -}}
  {{- end -}}
{{- end -}}

{{- define "app.resources.memory" -}}
  {{- $scope := index . 0 -}}
  {{- $memory := index . 1 -}}
  {{- if $scope.Values.lowResourceMode -}}
50Mi
  {{- else -}}
    {{- $memory -}}
  {{- end -}}
{{- end -}}
