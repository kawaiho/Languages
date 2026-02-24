Imports System.ComponentModel

Public Class BindTestFormViewModel
    Implements INotifyPropertyChanged

    'Private Sub NotifyPropertyChanged(<CallerMemberName()> Optional ByVal propertyName As String = Nothing)
    '    RaiseEvent PropertyChanged(Me, New PropertyChangedEventArgs(propertyName))
    'End Sub

    Private _ConnectID As String = String.Empty
    Public Property ConnectID As String
        Get
            Return _ConnectID
        End Get
        Set(value As String)
            _ConnectID = value
            RaiseEvent PropertyChanged(Me, New PropertyChangedEventArgs("ConnectID"))
            Debug.WriteLine("PropertyChanged")
            'NotifyPropertyChanged()
        End Set
    End Property

    Public Function connectIDTextBox_Validating() As Messager

        Dim msg As New Messager
        If _ConnectID = "ok" Then
            msg.Status = Messager.MessagerStatus.Ok
        Else
            msg.Status = Messager.MessagerStatus.Ng
            msg.Message = "入力に誤りがあります。"
        End If

        Return msg
    End Function

    Public Sub connectIDTextBox_Validated()

        ConnectID = _ConnectID.ToUpper()

    End Sub

    Public Event PropertyChanged(sender As Object, e As System.ComponentModel.PropertyChangedEventArgs) Implements System.ComponentModel.INotifyPropertyChanged.PropertyChanged
End Class
