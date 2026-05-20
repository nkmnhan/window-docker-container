# escape=`
# Build stage: .NET 10 SDK on Windows
FROM mcr.microsoft.com/dotnet/sdk:10.0-windowsservercore-ltsc2022 AS build
WORKDIR /src

COPY ["src/BlazorApp/BlazorApp.csproj", "src/BlazorApp/"]
RUN dotnet restore "src/BlazorApp/BlazorApp.csproj"

COPY . .
WORKDIR /src/src/BlazorApp
RUN dotnet publish "BlazorApp.csproj" -c Release -o /app/publish

# Runtime stage: .NET Framework 4.8 base + .NET 10 ASP.NET Core runtime
FROM mcr.microsoft.com/dotnet/framework/runtime:4.8-windowsservercore-ltsc2022

SHELL ["powershell", "-Command", "$ErrorActionPreference = 'Stop'; $ProgressPreference = 'SilentlyContinue';"]

RUN [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12; `
    Invoke-WebRequest -Uri 'https://dot.net/v1/dotnet-install.ps1' -OutFile C:\dotnet-install.ps1; `
    & C:\dotnet-install.ps1 -Runtime aspnetcore -Channel 10.0 -InstallDir 'C:\dotnet10'; `
    Remove-Item C:\dotnet-install.ps1

ENV DOTNET_ROOT=C:\dotnet10
ENV PATH=C:\dotnet10;C:\Windows\system32;C:\Windows;C:\Windows\System32\Wbem
ENV ASPNETCORE_URLS=http://+:8080
ENV ASPNETCORE_ENVIRONMENT=Production

WORKDIR /app
COPY --from=build /app/publish .
EXPOSE 8080
ENTRYPOINT ["C:\\dotnet10\\dotnet.exe", "BlazorApp.dll"]
