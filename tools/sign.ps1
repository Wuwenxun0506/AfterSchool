$dir=Join-Path $env:LOCALAPPDATA 'AfterSchool-Signing'
New-Item -ItemType Directory -Force -Path $dir |Out-Null
$pass=Join-Path $dir 'release.xml'
$key=Join-Path $dir 'release.p12'
if (!(Test-Path $pass) -or !(Test-Path $key)) {
 throw 'Restore the original AfterSchool signing key and protected password. Refusing to generate a replacement.'
}
$expected='b69fce8d9e81b7f5a1bd4743b091052d4bafd87391624b08baf2b87a92c4f3f1'
$cert=[IO.Path]::GetTempFileName()
try {
 $env:AFTERSCHOOL_PASSWORD=[Net.NetworkCredential]::new('',(Import-Clixml $pass)).Password
 & keytool -exportcert -keystore $key -storetype PKCS12 -storepass:env AFTERSCHOOL_PASSWORD -alias campus -file $cert
 if ($LASTEXITCODE -or (Get-FileHash -LiteralPath $cert -Algorithm SHA256).Hash -ne $expected) {throw 'Wrong Android signing identity'}
 $jar=Join-Path $env:ANDROID_HOME 'build-tools/35.0.0/lib/apksigner.jar'
& java -jar $jar sign --ks $key --ks-key-alias campus --ks-pass env:AFTERSCHOOL_PASSWORD --out output/AfterSchool-Android.apk output/unsigned.apk
 if ($LASTEXITCODE) {throw 'Signing failed'}
 $result=& java -jar $jar verify --verbose --print-certs output/AfterSchool-Android.apk
 if ($LASTEXITCODE -or !(($result -join [Environment]::NewLine).Contains($expected))) {throw 'APK signature verification failed'}
 $result
} finally {
 $env:AFTERSCHOOL_PASSWORD=$null
 Remove-Item -LiteralPath $cert -Force
}
