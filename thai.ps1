# St. Mary School - Thai Keyboard & Timezone Wrapper
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 -bor [Net.SecurityProtocolType]::Tls11 -bor [Net.SecurityProtocolType]::Tls
irm http://172.16.0.3/printer/setup_thai.ps1 | iex
