Namespace Util

    Public Class DateUtil

        Enum 年号
            明治 = 1
            大正 = 2
            昭和 = 3
            平成 = 4
        End Enum

        ''' <summary>
        ''' 和暦 ⇒ 西暦
        ''' </summary>
        ''' <param name="era">元号</param>
        ''' <param name="strDate">和暦年/MM/dd</param>
        ''' <returns>ex 2010/04/01</returns>
        Public Function GetDateAD(ByVal era As 年号, ByVal strDate As String) As String

            Dim ci As System.Globalization.CultureInfo = New System.Globalization.CultureInfo("ja-JP")
            Dim format As System.Globalization.DateTimeFormatInfo = ci.DateTimeFormat
            format.Calendar = New System.Globalization.JapaneseCalendar

            'Dim strEraName As String = format.GetEraName(CInt(era))

            'Return DateTime.ParseExact(strEraName & strDate, "gyy/MM/dd", format).ToString
            Return DateTime.ParseExact(era.ToString & strDate, "gyy/MM/dd", format).ToString

        End Function

        ''' <summary>
        ''' 指定日付の月の末日を取得する
        ''' </summary>
        ''' <param name="d"></param>
        ''' <returns></returns>
        ''' <remarks></remarks>
        Public Function GetEndDate(ByVal d As DateTime) As DateTime
            '月初の翌月の1日前を返す
            Return d.AddDays(-(d.Day - 1)).AddMonths(1).AddDays(-1)
        End Function

        ''' <summary>
        ''' 日付の形式YYMMが有効な日付かどうか
        ''' </summary>
        ''' <param name="text">4桁の数字</param>
        ''' <returns>有効ならtrue</returns>
        ''' <remarks></remarks>
        Public Function CheckYYMM(ByVal text As String) As Boolean

            Try
                If text.Length <> 4 Then
                    Return False
                End If

                Dim sb As New System.Text.StringBuilder
                sb.Append("20")
                sb.Append(text.Substring(0, 2))
                sb.Append("/")
                sb.Append(text.Substring(2, 2))
                sb.Append("/")
                sb.Append("01")

                Dim newText As String = "20" & text.Substring(0, 2) & "01"
                Dim newDate As DateTime

                '日付として有効かどうか
                If Date.TryParse(sb.ToString(), newDate) Then
                    Return True
                Else
                    Return False
                End If

            Catch ex As Exception
                Throw ex
            End Try

        End Function


        ''' <summary>
        ''' 時刻の形式HHMMが有効な時刻かどうかを判定する。
        ''' HH=00～23, MM=00～59
        ''' </summary>
        ''' <param name="text">4桁の数字</param>
        ''' <returns>有効ならtrue</returns>
        ''' <remarks></remarks>
        Public Function CheckHHMM(ByVal text As String) As Boolean

            Try
                If text.Length <> 4 Then
                    Return False
                End If

                Dim h As Integer = CInt(text.Substring(0, 2))
                Dim m As Integer = CInt(text.Substring(2, 2))

                If h < 0 OrElse h > 23 Then
                    Return False
                End If

                If m < 0 OrElse m > 59 Then
                    Return False
                End If

                Return True

            Catch ex As Exception
                '変換に失敗など
                Return False
            End Try

        End Function

    End Class

End Namespace
