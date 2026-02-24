Public Class CalcInputCheck

    Public Function Plus(ByVal int1 As Integer, ByVal int2 As Integer) As Integer

        If (int1 > 9) Or (int2 > 9) Then
            Throw New CalcException("10以上の数字の足し算は出来ません。")
        End If

        Dim intRtn As Integer = int1 + int2

        Return intRtn

    End Function

    Public Function Minus(ByVal int1 As Integer, ByVal int2 As Integer) As Integer

        If (int1 < int2) Then
            Throw New CalcException("答えがマイナスになる引き算は出来ません。")
        End If

        Dim intRtn As Integer = int1 - int2

        Return intRtn

    End Function

End Class

'アプリケーション例外（プログラムの途中でthrowする場合に使用する）
Public Class CalcException
    Inherits ApplicationException

    Public Sub New(ByVal msg As String)
        MyBase.New(msg)
    End Sub

End Class
