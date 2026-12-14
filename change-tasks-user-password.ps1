$NetBIOSAccount = "DOMAIN\spec_user"
$UPNAccount     = "spec_user@domain.local"

# Безопасный ввод нового пароля
$SecurePass = Read-Host "Введите новый пароль для $NetBIOSAccount" -AsSecureString
$BSTR = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($SecurePass)
$PlainPassword = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto($BSTR)

# Получаем все задачи, запущенные от любого из двух форматов имени
$Tasks = Get-ScheduledTask | Where-Object { 
    $_.Principal.UserId -eq $NetBIOSAccount -or $_.Principal.UserId -eq $UPNAccount 
}

if (-not $Tasks) {
    Write-Warning "Задачи для пользователя $NetBIOSAccount / $UPNAccount не найдены."
    exit
}

foreach ($Task in $Tasks) {
    Write-Host "Обновление задачи: $($Task.TaskPath)$($Task.TaskName) (Пользователь: $($Task.Principal.UserId))..." -ForegroundColor Cyan
    
    try {
        # Перерегистрируем задачу с тем же именем пользователя и новым паролем
        Set-ScheduledTask -TaskName $Task.TaskName -TaskPath $Task.TaskPath -User $Task.Principal.UserId -Password $PlainPassword -ErrorAction Stop | Out-Null
        Write-Host "  [OK] Пароль успешно обновлен." -ForegroundColor Green
    }
    catch {
        Write-Error "  [Ошибка] Не удалось обновить задачу $($Task.TaskName): $($_.Exception.Message)"
    }
}

# Очистка пароля из памяти
[System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($BSTR)
Clear-Variable PlainPassword