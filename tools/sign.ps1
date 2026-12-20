$dir=Join-Path $env:LOCALAPPDATA 'AfterSchool-Signing'
New-Item -ItemType Directory -Force -Path $dir |Out-Null
$pass=Join-Path $dir 'release.xml'
$key=Join-Path $dir 'release.p12'
if(!(Test-Path $pass) -and !(Test-Path $key)){
 $bytes=[byte[]]::new(32)
 [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
 $secure=ConvertTo-SecureString ([Convert]::ToBase64String($bytes)) -AsPlainText -Force
 $secure |Export-Clixml $pass
}
$env:AFTERSCHOOL_PASSWORD=[Net.NetworkCredential]::new('',(Import-Clixml $pass)).Password
if (!(Test-Path $key)){
 & keytool -genkeypair -keystore $key -storetype PKCS12 -storepass:env AFTERSCHOOL_PASSWORD -alias campus -keyalg RSA -keysize 3072 -validity 10000 -dname 'CN=AfterSchool'
 if ($LASTEXITCODE) {throw 'Signing key creation failed'}
}
$jar=Join-Path $env:ANDROID_HOME 'build-tools/35.0.0/lib/apksigner.jar'
& java -jar $jar sign --ks $key --ks-key-alias campus --ks-pass env:AFTERSCHOOL_PASSWORD --out output/AfterSchool-Android.apk output/unsigned.apk
$env:AFTERSCHOOL_PASSWORD=$null
if ($LASTEXITCODE) {throw 'Signing failed'}
& java -jar $jar verify --verbose output/AfterSchool-Android.apk
if ($LASTEXITCODE) {throw 'APK validation failed'}
