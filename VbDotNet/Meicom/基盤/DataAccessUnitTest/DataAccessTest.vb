Imports DataAccess
Imports System.Text
Imports Microsoft.VisualStudio.TestTools.UnitTesting
Imports Entity
Imports Basis

<TestClass()> Public Class DataAccessTest

#Region "BaseSQLDataAccess‚ÌƒeƒXƒg"

    Private _ZkwtImportSanteiLogic As New ZkwtImportSanteiLogic
    Private _TempTableLogic As New TempTableLogic

    <TestMethod()> Public Sub TempTableTest()
        Assert.AreEqual(True, _TempTableLogic.PrepareForTest())
        Assert.AreEqual(True, _TempTableLogic.ExecDML(False))
        Assert.AreEqual(True, _TempTableLogic.CleanAfterTest())
    End Sub

    <TestMethod()> Public Sub SQLServerSelectAll()
        Assert.AreEqual(True, _ZkwtImportSanteiLogic.SelectOnSQLServer(False))
        Assert.AreEqual(True, _ZkwtImportSanteiLogic.SelectToSnakeCaseOnSQLServer(False))
        Assert.AreEqual(True, _ZkwtImportSanteiLogic.SelectNoAutoOnSQLServer(False))
    End Sub

    <TestMethod()> Public Sub SQLServerSelectErrorAll()
        Dim result As Boolean

        Try
            result = _ZkwtImportSanteiLogic.SelectOnSQLServer(True)
        Catch ex As Exception
            Assert.IsFalse(result)
        End Try

        Try
            result = _ZkwtImportSanteiLogic.SelectToSnakeCaseOnSQLServer(True)
        Catch ex As Exception
            Assert.IsFalse(result)
        End Try

        Try
            result = _ZkwtImportSanteiLogic.SelectNoAutoOnSQLServer(True)
        Catch ex As Exception
            Assert.IsFalse(result)
        End Try

    End Sub

    <TestMethod()> Public Sub SQLServerUpdateAll()
        Dim result As Boolean
        Assert.AreEqual(True, _ZkwtImportSanteiLogic.UpdateOnSQLServer(False))

        Try
            result = _ZkwtImportSanteiLogic.UpdateOnSQLServer(True)
        Catch ex As Exception
            Assert.IsFalse(result)
        End Try
    End Sub

#End Region

End Class
