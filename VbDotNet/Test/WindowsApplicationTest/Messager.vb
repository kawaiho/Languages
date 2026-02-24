Public Class Messager
    Public Enum MessagerStatus
        Ok
        Ng
    End Enum

    Private _Status As MessagerStatus
    Public Property Status As MessagerStatus
        Get
            Return _Status
        End Get
        Set(value As MessagerStatus)
            _Status = value
        End Set
    End Property

    Private _Message As String = String.Empty
    Public Property Message As String
        Get
            Return _Message
        End Get
        Set(value As String)
            _Message = value
        End Set
    End Property

End Class
