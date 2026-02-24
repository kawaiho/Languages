Namespace FileUtil

    ''' <summary>
    ''' ファイルの入出力を扱うクラス
    ''' </summary>
    ''' <remarks></remarks>
    Public Class FileIO

        'ファイル出力
        ''' <summary>
        ''' ファイル出力の連続処理
        ''' </summary>
        ''' <param name="list">ファイル名とファイル内容をもつクラスのリスト。ファイル名は拡張子を除く。</param>
        ''' <param name="outputPath">出力パス。最後尾に\は付いていても付いてなくてもよい。例1）C:\Temp 例2）C:\Temp\</param>
        ''' <param name="extension">出力ファイルの拡張子</param>
        ''' <remarks>
        ''' 拡張子は全て統一。
        ''' 同じファイルが存在する場合は、追加する。
        ''' 複数の出力ファイルが引数になるので、このメソッドの呼び出しは１度でよい。
        ''' </remarks>
        Public Sub OutputToFile(ByVal list As List(Of DefFileOutputSimple), ByVal outputPath As String, ByVal extension As String)

            Dim sw As System.IO.StreamWriter = Nothing

            Try
                Dim tempData As New DefFileOutputSimple
                Dim outFullPath As New StringBuilder
                Dim outputPathNew As String = String.Empty

                If outputPath.Substring(outputPath.Length - 1).Equals("\") Then
                    outputPathNew = outputPath
                Else
                    outputPathNew = outputPath & "\"
                End If

                For i As Integer = 0 To list.Count - 1
                    tempData = list(i)

                    outFullPath.Append(outputPathNew)
                    outFullPath.Append(tempData.FileName)
                    outFullPath.Append(".")
                    outFullPath.Append(extension)

                    'Console.WriteLine(outFullPath.ToString & "," & tempData.Content)

                    'ファイルを上書きし、Shift JISで書き込む
                    sw = New System.IO.StreamWriter(outFullPath.ToString, True, System.Text.Encoding.GetEncoding(932))
                    sw.Write(tempData.Content)
                    sw.Close()

                    outFullPath.Length = 0

                Next

            Catch ex As Exception
                Throw ex
            Finally
                If sw IsNot Nothing Then
                    sw.Close()
                    sw.Dispose()
                End If
            End Try

        End Sub

        Public Sub DictToFile(ByVal dict As Dictionary(Of String, String), ByVal filename As String)

            Try
                'ファイルの作成(ディレクトリも作成される)
                '⇒絶対パス指定の場合、ファイルが無いと例外(ファイルが無い)が発生する為、あらかじめ作成しておく
                Dim c As New FileUtil.FileMethod
                c.CreateFile(filename)

                '保存
                Dim sw As New System.IO.StreamWriter(filename, False, System.Text.Encoding.GetEncoding(932))
                For Each s As KeyValuePair(Of String, String) In dict
                    sw.Write(s.Key)
                    sw.Write(",")
                    sw.Write(s.Value)
                    sw.WriteLine()
                Next

                '閉じる
                sw.Close()

            Catch ex As Exception
                Throw ex
            End Try

        End Sub

        Public Sub DictFromFile(ByRef dict As Dictionary(Of String, String), ByVal filename As String)

            Try
                'Shift-JISコードとして開く
                Dim sr As New System.IO.StreamReader(filename, System.Text.Encoding.GetEncoding(932))
                Dim s As String = sr.ReadToEnd()
                sr.Close()

                Dim arr As ArrayList = CsvToArrayList2(s)

                For Each line As ArrayList In arr

                    dict.Add(line.Item(0).ToString(), line.Item(1).ToString())

                Next

            Catch ex As Exception
                Throw ex
            End Try

        End Sub

        Private Function CsvToArrayList2(ByVal csvText As String) _
        As System.Collections.ArrayList
            '前後の改行を削除しておく
            csvText = csvText.Trim( _
                New Char() {ControlChars.Cr, ControlChars.Lf})

            Dim csvRecords As New System.Collections.ArrayList
            Dim csvFields As New System.Collections.ArrayList

            Dim csvTextLength As Integer = csvText.Length
            Dim startPos As Integer = 0
            Dim endPos As Integer = 0
            Dim field As String = ""

            While True
                '空白を飛ばす
                While startPos < csvTextLength _
                    AndAlso (csvText.Chars(startPos) = " "c _
                    OrElse csvText.Chars(startPos) = ControlChars.Tab)
                    startPos += 1
                End While

                'データの最後の位置を取得
                If startPos < csvTextLength _
                    AndAlso csvText.Chars(startPos) = ControlChars.Quote Then
                    '"で囲まれているとき
                    '最後の"を探す
                    endPos = startPos
                    While True
                        endPos = csvText.IndexOf(ControlChars.Quote, endPos + 1)
                        If endPos < 0 Then
                            Throw New ApplicationException("""が不正")
                        End If
                        '"が2つ続かない時は終了
                        If endPos + 1 = csvTextLength OrElse _
                            csvText.Chars((endPos + 1)) <> ControlChars.Quote Then
                            Exit While
                        End If
                        '"が2つ続く
                        endPos += 1
                    End While

                    '一つのフィールドを取り出す
                    field = csvText.Substring(startPos, endPos - startPos + 1)
                    '""を"にする
                    field = field.Substring(1, field.Length - 2). _
                        Replace("""""", """")

                    endPos += 1
                    '空白を飛ばす
                    While endPos < csvTextLength AndAlso _
                        csvText.Chars(endPos) <> ","c AndAlso _
                        csvText.Chars(endPos) <> ControlChars.Lf
                        endPos += 1
                    End While
                Else
                    '"で囲まれていない
                    'カンマか改行の位置
                    endPos = startPos
                    While endPos < csvTextLength AndAlso _
                        csvText.Chars(endPos) <> ","c AndAlso _
                        csvText.Chars(endPos) <> ControlChars.Lf
                        endPos += 1
                    End While

                    '一つのフィールドを取り出す
                    field = csvText.Substring(startPos, endPos - startPos)
                    '後の空白を削除
                    field = field.TrimEnd()
                End If

                'フィールドの追加
                csvFields.Add(field)

                '行の終了か調べる
                If endPos >= csvTextLength OrElse _
                    csvText.Chars(endPos) = ControlChars.Lf Then
                    '行の終了
                    'レコードの追加
                    csvFields.TrimToSize()
                    csvRecords.Add(csvFields)
                    csvFields = New System.Collections.ArrayList( _
                        csvFields.Count)

                    If endPos >= csvTextLength Then
                        '終了
                        Exit While
                    End If
                End If

                '次のデータの開始位置
                startPos = endPos + 1
            End While

            csvRecords.TrimToSize()
            Return csvRecords
        End Function


    End Class

End Namespace
