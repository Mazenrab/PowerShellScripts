$Account = "domain\spec_user"
# Безопасный ввод нового пароля (символы не отображаются при вводе)
$SecurePass = Read-Host "Введите новый пароль для $Account" -AsSecureString
$BSTR = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($SecurePass)
$PlainPassword = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto($BSTR)

# Находим все службы, запущенные от указанного пользователя
$Services = Get-CimInstance -ClassName Win32_Service -Filter "StartName = '$($Account.Replace('\','\\'))'"

if (-not $Services) {
    Write-Warning "Службы для пользователя $Account не найдены."
    exit
}

foreach ($Service in $Services) {
    Write-Host "Обновление пароля для службы: $($Service.Name) ($($Service.DisplayName))..." -ForegroundColor Cyan
    
    # Метод Change принимает параметры: DisplayName, PathName, ServiceType, ErrorControl, StartMode, DesktopInteract, StartName, StartPassword
    $Result = Invoke-CimMethod -InputObject $Service -MethodName Change -Arguments @{
        StartPassword = $PlainPassword
    }

    if ($Result.ReturnValue -eq 0) {
        Write-Host "  [OK] Пароль успешно изменен." -ForegroundColor Green
        
        # Перезапуск службы, если она была запущена
        if ($Service.State -eq "Running") {
            Write-Host "  Перезапуск службы $($Service.Name)..." -ForegroundColor Yellow
            Restart-Service -Name $Service.Name -Force
        }
    } else {
        Write-Error "  [Ошибка] Не удалось изменить пароль для $($Service.Name). Код ошибки WMI: $($Result.ReturnValue)"
    }
}

# Очистка пароля из памяти
[System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($BSTR)
Clear-Variable PlainPassword