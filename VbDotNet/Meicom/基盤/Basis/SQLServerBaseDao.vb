Public Class SQLServerBaseDao

    Protected DataAccess As BaseSQLDataAccess

    Public Sub New(ByVal da As BaseSQLDataAccess)
        DataAccess = da
    End Sub

End Class
