Imports System.Globalization

Namespace Util

    ''' <summary>
    ''' いろいろな変換を扱うクラス
    ''' </summary>
    ''' <remarks></remarks>
    Public Class ConvertUtil

#Region "文字列 ⇒ 数値"

        ''' <summary>
        ''' 文字列の数値変換。変換エラーはnothingを返す。
        ''' </summary>
        ''' <param name="target">対象文字列</param>
        ''' <returns>nullable型のint32</returns>
        ''' <remarks></remarks>
        Public Shared Function ToInt32(ByVal target As String) As Nullable(Of Int32)

            Dim result As Integer

            Dim b As Boolean = Int32.TryParse(target, NumberStyles.Any, NumberFormatInfo.CurrentInfo, result)

            If b Then
                Return result
            Else
                Return Nothing
            End If

        End Function

#End Region

#Region "CSVデータ ⇒ データテーブル"

        Public Function ListStoDt(ByVal list As List(Of List(Of String)), ByVal isCol As Boolean) As DataTable

            Dim row As DataRow
            Dim dt As New DataTable
            Dim start As Integer

            Try
                If isCol Then
                    '1行目を列名とする
                    For i As Integer = 0 To list(0).Count - 1
                        dt.Columns.Add(list(0)(i))
                    Next

                    start = 1

                Else
                    '1行目を列名としない
                    For i As Integer = 0 To list(0).Count - 1
                        dt.Columns.Add("仮列名" & i + 1)
                    Next

                    start = 0

                End If

                If isCol Then
                End If

                'データを追加する
                For r As Integer = start To list.Count - 1

                    row = dt.NewRow

                    For c As Integer = 0 To dt.Columns.Count - 1
                        row(c) = list(r)(c)
                    Next

                    dt.Rows.Add(row)
                    row = Nothing

                Next

            Catch ex As Exception
                Throw New Exception(String.Empty, ex)
            Finally
                If dt IsNot Nothing Then
                    dt.Dispose()
                End If
            End Try

            Return dt

        End Function

#End Region

#Region "Dictionary_IS ⇒ ArrayList"

        Public Function DictIStoArray(ByVal dict As Dictionary(Of Integer, String)) As ArrayList

            Dim arr As New ArrayList
            Dim keyPair As KeyValuePair(Of Integer, String)

            Try

                For Each keyPair In dict
                    arr.Add(keyPair.Value)
                Next

            Catch ex As Exception
                Throw New Exception(String.Empty, ex)
            End Try

            Return arr

        End Function

#End Region

#Region "Dictionary(Of Integer, Dictionary(Of String, String)) ⇒ データテーブル"
        '(行番号,(列名,値)) → データテーブル
        '行番号は1から開始

        Public Function DictISStoDt(ByVal dic As Dictionary(Of Integer, Dictionary(Of String, String))) As DataTable

            Dim row As DataRow
            Dim line As Dictionary(Of String, String)
            Dim dt As New DataTable

            Try
                '列名を追加
                line = DirectCast(dic(1), Dictionary(Of String, String))

                Dim keyPairCol As System.Collections.Generic.KeyValuePair(Of String, String)

                For Each keyPairCol In line
                    dt.Columns.Add(keyPairCol.Key)
                Next

                'データを追加する
                For r As Integer = 1 To dic.Count

                    row = dt.NewRow
                    line = DirectCast(dic(r), Dictionary(Of String, String))

                    Dim keyPair As System.Collections.Generic.KeyValuePair(Of String, String)

                    For Each keyPair In line
                        row(keyPair.Key) = keyPair.Value
                    Next

                    dt.Rows.Add(row)
                    row = Nothing

                Next

            Catch ex As Exception
                Throw New Exception(String.Empty, ex)
            Finally
                If dt IsNot Nothing Then
                    dt.Dispose()
                End If
            End Try

            Return dt

        End Function

#End Region

    End Class

End Namespace
