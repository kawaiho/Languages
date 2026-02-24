Namespace Util.String

    Public Class Count

        ''' <summary>
        ''' テキストの中に指定文字列がいくつ含まれるか
        ''' </summary>
        ''' <param name="text">調べる対象のテキスト</param>
        ''' <param name="str">この文字が何件あるか</param>
        ''' <returns></returns>
        ''' <remarks>aaaの中に含まれるaaの件数は1件と計算する</remarks>
        Function GetStringCount(ByVal text As String, ByVal str As String) As Integer

            Dim cnt As Integer

            '引数チェック
            If str.Length = 0 Then
                Return cnt
            End If

            Dim strLen As Integer = str.Length
            Dim textLen As Integer = text.Length
            Dim repLen As Integer = text.Replace(str, "").Length

            Dim remainder As Integer '余り
            Dim quotient As Integer '商

            '計算
            quotient = (textLen - repLen) \ strLen
            remainder = (textLen - repLen) Mod strLen

            If quotient > 0 Then

                If remainder <> 0 Then
                    '本来ない
                    cnt = 0
                Else
                    cnt = quotient
                End If

            End If

            Return cnt

        End Function

    End Class

End Namespace
