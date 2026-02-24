<?xml version="1.0" encoding="utf-8"?>
<configuration>
  <configSections>
    <!-- For more information on Entity Framework configuration, visit http://go.microsoft.com/fwlink/?LinkID=237468 -->
    <section name="entityFramework" type="System.Data.Entity.Internal.ConfigFile.EntityFrameworkSection, EntityFramework, Version=4.4.0.0, Culture=neutral, PublicKeyToken=b77a5c561934e089" requirePermission="false" />
  </configSections>
  <entityFramework>
    <defaultConnectionFactory type="System.Data.Entity.Infrastructure.SqlConnectionFactory, EntityFramework" />
  </entityFramework>
<connectionStrings><add name="VizEntities" connectionString="metadata=res://*/Models.VizModel.csdl|res://*/Models.VizModel.ssdl|res://*/Models.VizModel.msl;provider=System.Data.SqlClient;provider connection string=&quot;Data Source=172.16.5.129\ST;Initial Catalog=Viz;Persist Security Info=True;User ID=VIZ;Password=VIZ;MultipleActiveResultSets=True;Application Name=EntityFramework&quot;" providerName="System.Data.EntityClient" /></connectionStrings></configuration>