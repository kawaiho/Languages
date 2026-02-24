Namespace Util.String

    ''' <summary>
    ''' 文字列を加工するクラス
    ''' </summary>
    ''' <remarks></remarks>
    Public Class Conversion

#Region "日付型に変換する"

        ''' <summary>
        ''' 文字列型の数字を日付型に変換する。
        ''' </summary>
        ''' <param name="strDt">文字列型の日付</param>
        ''' <returns>日付型の日付</returns>
        ''' <remarks>
        ''' ○変換例
        ''' 今日が2009/01/01なら
        ''' 5⇒2009/01/05
        ''' 15⇒2009/01/15
        ''' 815⇒2009/08/15
        ''' 0815⇒2009/08/15
        ''' 50815⇒2005/08/15
        ''' 050815⇒2005/08/15
        ''' 0050815⇒2005/08/15
        ''' 20050815⇒2005/08/15
        ''' 9桁以上⇒例外エラー
        ''' </remarks>
        Public Function GetDate(ByVal strDt As String) As Date
            Return GetDateFromString(strDt.Replace("/", ""))
        End Function

        ''' <summary>
        ''' 数値型の日付を日付型に変換する。
        ''' </summary>
        ''' <param name="intDt">文字列型の日付</param>
        ''' <returns>日付型の日付</returns>
        ''' <remarks>
        ''' ○変換例
        ''' 今日が2009/01/01なら
        ''' 5⇒2009/01/05
        ''' 15⇒2009/01/15
        ''' 815⇒2009/08/15
        ''' 0815⇒2009/08/15
        ''' 50815⇒2005/08/15
        ''' 050815⇒2005/08/15
        ''' 0050815⇒2005/08/15
        ''' 20050815⇒2005/08/15
        ''' 9桁以上⇒例外エラー
        ''' </remarks>
        Public Function GetDate(ByVal intDt As Integer) As Date
            Return GetDateFromString(intDt.ToString())
        End Function

        Private Function GetDateFromString(ByVal strDt As String) As Date

            Dim len As Integer = strDt.Length
            Dim strNow As String = Now.ToString("yyyyMMdd")

            Dim strAns8 As String = String.Empty
            Dim strAnsSlash As New System.Text.StringBuilder
            Dim dtAns As Date

            If len > 8 Then
                Throw New Exception("8桁を超えています。")
            ElseIf len = 0 Then
                Throw New Exception("引数が0桁です。")
            End If

            If Not Integer.TryParse(strDt, 0) Then
                Throw New Exception("数字以外の文字が含まれています。")
            End If

            Select Case len
                Case 1
                    strAns8 = strNow.Substring(0, 7) & strDt
                Case 2
                    strAns8 = strNow.Substring(0, 6) & strDt
                Case 3
                    strAns8 = strNow.Substring(0, 4) & "0" & strDt
                Case 4
                    strAns8 = strNow.Substring(0, 4) & strDt
                Case 5
                    strAns8 = strNow.Substring(0, 3) & strDt
                Case 6
                    strAns8 = strNow.Substring(0, 2) & strDt
                Case 7
                    strAns8 = strNow.Substring(0, 1) & strDt
                Case 8
                    strAns8 = strDt
            End Select

            strAnsSlash.Append(strAns8.Substring(0, 4))
            strAnsSlash.Append("/")
            strAnsSlash.Append(strAns8.Substring(4, 2))
            strAnsSlash.Append("/")
            strAnsSlash.Append(strAns8.Substring(6, 2))

            dtAns = CDate(strAnsSlash.ToString())

            Return dtAns

        End Function

#End Region

        ''' <summary>
        ''' 名前の後ろの数字を取り除く。
        ''' 全て数字の場合は空文字を返す。
        ''' 全角数字、ローマ数字でも数字と見なすが、漢数字は数字とみなさない
        ''' 【例1】TextBox1 → TextBox
        ''' 【例2】TextBox10 → TextBox
        ''' </summary>
        ''' <param name="name">名前</param>
        Public Function GetNameRemoveSeqNo(ByVal name As String) As String

            Try
                Dim rtnName As String = name

                For i As Integer = 0 To name.Length - 1

                    If Char.IsNumber(rtnName, rtnName.Length - 1) Then
                        rtnName = rtnName.Remove(rtnName.Length - 1)
                    Else
                        Exit For
                    End If

                Next

                Return rtnName

            Catch ex As Exception
                Throw ex
            End Try

        End Function

        ''' <summary>
        ''' 同じ文字列を指定回数分連結して返す。
        ''' 【例1】GetJoinedText("a",3) → "aaa"
        ''' </summary>
        ''' <param name="str">連結する文字列</param>
        ''' <param name="cnt">連結する数</param>
        ''' <returns>加工された文字列</returns>
        Public Function GetJoinedText(ByVal str As String, ByVal cnt As Short) As String

            Dim rtn As String = ""

            If cnt = 0 Then
                Return rtn
            End If

            For i As Short = 1 To cnt
                rtn = rtn & str
            Next

            Return rtn

        End Function


        ''' <summary>
        ''' 文字の間に指定桁数の半角スペースを挿入。
        ''' ﾞﾟのばあいは挿入しない。
        ''' 【例】GetMojiSpace("abcd",3) ⇒ "a   b   c   d"
        ''' </summary>
        ''' <param name="moji">対象文字列</param>
        ''' <param name="num">挿入したい半角スペースの数</param>
        ''' <returns>加工された文字列</returns>
        Public Function GetMojiSpace(ByVal moji As String, ByVal num As Integer) As String

            '対象文字列の長さをチェック
            If moji.Length < 2 Then
                Return moji
            End If

            '半角スペースの数をチェック
            If num < 1 Then
                Return moji
            End If

            '対象文字列をChar型の１次元配列に変換する
            Dim arrChar As Char() = moji.ToCharArray()

            Dim strRtn As New StringBuilder(String.Empty)
            Dim strSpace As New StringBuilder(String.Empty)

            'スペース挿入しない文字
            Dim strPermit As String = String.Empty
            strPermit = "ﾞﾟ"

            'スペースの塊を作成
            For i As Integer = 1 To num
                strSpace.Append(" ")
            Next

            '▼作成開始

            '最初の文字
            strRtn.Append(arrChar(0))

            '２文字目以降
            For i As Integer = 1 To arrChar.Length - 1
                If strPermit.IndexOf(arrChar(i)) < 0 Then
                    strRtn.Append(strSpace)
                End If
                strRtn.Append(arrChar(i))
            Next

            '▲作成終了

            Return strRtn.ToString()

        End Function

        ''' <summary>
        ''' 文字配列をカンマ区切りする。
        ''' </summary>
        ''' <param name="strArg">対象文字の配列</param>
        ''' <param name="isQuotation">コーテーションをつけるかどうか</param>
        ''' <returns>加工された文字列</returns>
        Public Function AddComma(ByVal strArg() As String, ByVal isQuotation As Boolean) As String

            Dim sb As New StringBuilder

            For i As Integer = 0 To strArg.Length - 1

                If isQuotation Then
                    sb.Append("'")
                End If

                sb.Append(strArg(i))

                If isQuotation Then
                    sb.Append("'")
                End If

                If Not i = strArg.Length - 1 Then
                    sb.Append(",")
                End If
            Next

            Return sb.ToString()

        End Function

        ''' <summary>
        ''' 数値の配列をカンマ区切りする。
        ''' </summary>
        ''' <param name="intArg">対象数値の配列</param>
        ''' <param name="isQuotation">コーテーションをつけるかどうか</param>
        ''' <returns>加工された文字列</returns>
        Public Function AddComma(ByVal intArg() As Integer, ByVal isQuotation As Boolean) As String

            Dim sb As New StringBuilder

            For i As Integer = 0 To intArg.Length - 1

                If isQuotation Then
                    sb.Append("'")
                End If

                sb.Append(intArg(i))

                If isQuotation Then
                    sb.Append("'")
                End If

                If Not i = intArg.Length - 1 Then
                    sb.Append(",")
                End If
            Next

            Return sb.ToString()

        End Function

        ''' <summary>
        ''' 数値の配列をカンマ区切りする。
        ''' </summary>
        ''' <param name="intArg">対象数値の配列(short型)</param>
        ''' <param name="isQuotation">コーテーションをつけるかどうか</param>
        ''' <returns>加工された文字列</returns>
        Public Function AddComma(ByVal intArg() As Int16, ByVal isQuotation As Boolean) As String

            Dim sb As New StringBuilder

            For i As Integer = 0 To intArg.Length - 1

                If isQuotation Then
                    sb.Append("'")
                End If

                sb.Append(intArg(i))

                If isQuotation Then
                    sb.Append("'")
                End If

                If Not i = intArg.Length - 1 Then
                    sb.Append(",")
                End If
            Next

            Return sb.ToString()

        End Function

        ''' ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
        ''' <summary>
        ''' シングルクォーテーションをつけて返す。
        ''' Null または Nothing の場合は空文字を返す。
        ''' </summary>
        ''' <param name="value">対象文字列</param>
        ''' <returns>変換された値</returns>
        ''' ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
        Public Function AddSingleQuotation(ByVal value As Object) As String

            If value Is System.DBNull.Value OrElse value Is Nothing Then
                Return ""
            End If

            Return "'" & value.ToString & "'"

        End Function

        ''' <summary>
        ''' 電話番号、FAX番号などの3つの文字列を結合する
        ''' </summary>
        ''' <param name="no1"></param>
        ''' <param name="no2"></param>
        ''' <param name="no3"></param>
        ''' <param name="con">電話番号なら - 、無しなら空文字を指定する</param>
        Public Function Get結合文字列(ByVal no1 As Object, ByVal no2 As Object, ByVal no3 As Object, ByVal con As String) As String

            Dim rtnNo As New StringBuilder

            Dim strNo1 As String = String.Empty
            Dim strNo2 As String = String.Empty
            Dim strNo3 As String = String.Empty

            If no1 Is Nothing OrElse TypeOf no1 Is DBNull Then
                strNo1 = ""
            Else
                strNo1 = no1.ToString()
            End If

            If no2 Is Nothing OrElse TypeOf no2 Is DBNull Then
                strNo2 = ""
            Else
                strNo2 = no2.ToString()
            End If

            If no3 Is Nothing OrElse TypeOf no3 Is DBNull Then
                strNo3 = ""
            Else
                strNo3 = no3.ToString()
            End If

            rtnNo.Append(strNo1)
            rtnNo.Append(con)
            rtnNo.Append(strNo2)
            rtnNo.Append(con)
            rtnNo.Append(strNo3)

            Return rtnNo.ToString

        End Function

    End Class

End Namespace
