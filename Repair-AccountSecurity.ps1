[CmdletBinding(SupportsShouldProcess=$true)]
param(
    [Parameter(Mandatory)][string]$UserName,
    [switch]$EnableAccount,
    [switch]$DisableAccount,
    [switch]$RequirePasswordChange,
    [switch]$RemoveFromAdministrators,
    [securestring]$NewPassword,
    [switch]$ResetPassword,
    [string]$OutputPath="$env:USERPROFILE\Desktop\AccountSecurityRepair"
)
$ErrorActionPreference='Stop'
New-Item -ItemType Directory -Path $OutputPath -Force|Out-Null
$Log=Join-Path $OutputPath ("repair-{0:yyyyMMdd-HHmmss}.log"-f(Get-Date))
function L($m){"$(Get-Date -Format s) $m"|Tee-Object -FilePath $Log -Append}
if(-not($EnableAccount-or$DisableAccount-or$RequirePasswordChange-or$RemoveFromAdministrators-or$ResetPassword)){throw'Choose at least one repair action.'}
$u=Get-LocalUser $UserName -ErrorAction Stop
$u|Export-Clixml (Join-Path $OutputPath 'before.xml')
if($DisableAccount-and$u.Name-eq$env:USERNAME){throw'Refusing to disable the current account.'}
if($EnableAccount-and$PSCmdlet.ShouldProcess($UserName,'Enable account')){Enable-LocalUser $UserName;L'Account enabled.'}
if($DisableAccount-and$PSCmdlet.ShouldProcess($UserName,'Disable account')){Disable-LocalUser $UserName;L'Account disabled.'}
if($ResetPassword){if(-not$NewPassword){throw'-NewPassword is required.'};if($PSCmdlet.ShouldProcess($UserName,'Reset local password')){Set-LocalUser -Name $UserName -Password $NewPassword;L'Password reset completed.'}}
if($RequirePasswordChange-and$PSCmdlet.ShouldProcess($UserName,'Require password change')){net user $UserName /logonpasswordchg:yes|Tee-Object -FilePath $Log -Append;L'Password change requirement applied.'}
if($RemoveFromAdministrators){
    $members=Get-LocalGroupMember Administrators
    if(($members|Where-Object ObjectClass-eq'User').Count-le1){throw'Refusing to remove the final administrator account.'}
    if($PSCmdlet.ShouldProcess($UserName,'Remove from Administrators')){Remove-LocalGroupMember Administrators $UserName;L'Administrator membership removed.'}
}
Get-LocalUser $UserName|Export-Clixml (Join-Path $OutputPath 'after.xml')
L'Repair workflow finished.'
