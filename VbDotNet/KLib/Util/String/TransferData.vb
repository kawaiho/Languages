Namespace Util.String

    ''' <summary>
    ''' データを転送するクラス
    ''' </summary>
    ''' <remarks>
    ''' nothing や DBNull に対応しているが、対応法には改善の余地有り。
    ''' </remarks>
    Public Class TransferData

        ''' <summary>
        ''' String型にitemの値を転送する。
        ''' itemの値がnothing、DBNullの場合は、空文字を転送する
        ''' </summary>
        ''' <param name="stringType">転送されるString型の変数</param>
        ''' <param name="item">転送したい値を持つオブジェクト</param>
        Public Sub SetValue(ByRef stringType As String, ByVal item As Object)

            If item Is Nothing OrElse TypeOf item Is DBNull Then
                stringType = ""
            Else
                stringType = item.ToString
            End If

        End Sub

        ''' <summary>
        ''' ShortType型にitemの値を転送する。
        ''' itemの値がnothing、DBNullの場合は、Nothingを転送する
        ''' </summary>
        ''' <param name="shortType">転送されるString型の変数</param>
        ''' <param name="item">転送したい値を持つオブジェクト</param>
        Public Sub SetValue(ByRef shortType As Short, ByVal item As Object)

            If item Is Nothing OrElse TypeOf item Is DBNull Then
                shortType = Nothing
            Else
                shortType = CShort(item)
            End If

        End Sub

        ''' <summary>
        ''' IntegerType型にitemの値を転送する。
        ''' itemの値がnothing、DBNullの場合は、Nothingを転送する
        ''' </summary>
        ''' <param name="integerType">転送されるString型の変数</param>
        ''' <param name="item">転送したい値を持つオブジェクト</param>
        Public Sub SetValue(ByRef integerType As Integer, ByVal item As Object)

            If item Is Nothing OrElse TypeOf item Is DBNull Then
                integerType = Nothing
            Else
                integerType = CInt(item)
            End If

        End Sub

        ''' <summary>
        ''' LongType型にitemの値を転送する。
        ''' itemの値がnothing、DBNullの場合は、Nothingを転送する
        ''' </summary>
        ''' <param name="longType">転送されるString型の変数</param>
        ''' <param name="item">転送したい値を持つオブジェクト</param>
        Public Sub SetValue(ByRef longType As Long, ByVal item As Object)

            If item Is Nothing OrElse TypeOf item Is DBNull Then
                longType = Nothing
            Else
                longType = CLng(item)
            End If

        End Sub

        ''' <summary>
        ''' dateType型にitemの値を転送する。
        ''' itemの値がnothing、DBNullの場合は、Nothingを転送する
        ''' </summary>
        ''' <param name="dateType">転送されるString型の変数</param>
        ''' <param name="item">転送したい値を持つオブジェクト</param>
        Public Sub SetValue(ByRef dateType As Date, ByVal item As Object)

            If item Is Nothing OrElse TypeOf item Is DBNull Then
                dateType = Nothing
            Else
                dateType = CDate(item)
            End If

        End Sub


    End Class

End Namespace
