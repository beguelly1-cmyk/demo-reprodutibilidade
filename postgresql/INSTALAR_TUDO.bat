@echo off
rem Duplo clique: faz tudo sozinho (instala o PostgreSQL se faltar, baixa os dados se faltarem,
rem cria o banco e carrega os dados).
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0sistema\tudo.ps1"
echo.
echo Terminou. Se apareceu a mensagem "Pronto!" em verde, deu tudo certo.
echo Se abriu uma janela nova de administrador, continue por la (esta pode ser fechada).
pause
