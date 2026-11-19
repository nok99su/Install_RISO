# St. Mary School - Fonts Wrapper
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 -bor [Net.SecurityProtocolType]::Tls11 -bor [Net.SecurityProtocolType]::Tls
irm http://172.16.0.3/printer/install_fonts.ps1 | iex
