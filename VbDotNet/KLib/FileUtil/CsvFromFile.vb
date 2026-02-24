Namespace FileUtil

    ''' <summary>
    ''' ＣＳＶファイルを読み込んで内部データとして保持する
    ''' </summary>
    ''' <remarks>
    ''' ・ファイルの１行目はヘッダー列として扱う。
    ''' ・ＣＳＶヘッダーの列名に重複がある場合、例えば列Ａが３つあったら、( 列Ａ、列Ａ_、列Ａ__ )として保存している。
    ''' ・重複がある列名を指定した場合は、一番若い列が対象として扱われる。
    ''' ・行番号、列番号は１始まりとする。
    '''   ただし、クラス内で処理する配列データ(_csvArrData)はゼロ始まりで扱っている(しか出来ない)。
    ''' ・ＣＳＶデータ列数はヘッダー列数と一致する。つまりヘッダー列数をオーバーしているＣＳＶデータは無視される。
    ''' ・例外クラス、CsvColumnNotFoundException（指定された列番号または列名が存在しない）
    ''' </remarks>
    Public Class CsvFromFile

#Region "変数"

        'ファイル名
        Private _CsvFileName As String = String.Empty
        ReadOnly Property CsvFileName() As String
            Get
                Return _CsvFileName
            End Get
        End Property

        'エンコード
        Private strEncoding As String = String.Empty
        'テキスト文字
        Private csvText As String = String.Empty

        'ＣＳＶデータ＝{(行No,列No,列名), 値} ⇒ 列No は1始まり
        Private _csvAllData As Dictionary(Of CsvDataKey, String)
        'ＣＳＶ配列データ＝２次元配列
        Private _csvArrData As String(,)
        'ＣＳＶヘッダー＝{列No,列名} ⇒ 列No は1始まり
        Private _csvHead As Dictionary(Of Integer, String)
        'ＣＳＶデータテーブル
        Private _csvDataTable As DataTable
        Public ReadOnly Property CsvDataTable() As DataTable
            Get
                Return _csvDataTable
            End Get
        End Property

#End Region

#Region "コンストラクタ"

        Public Sub New(ByVal file As String)
            _CsvFileName = file
            strEncoding = KConst.Encode.SHIFT
            Constructor()
        End Sub

        Public Sub New(ByVal file As String, ByVal encoding As String)
            _CsvFileName = file
            strEncoding = encoding
            Constructor()
        End Sub

        Private Sub Constructor()

            _csvAllData = New Dictionary(Of CsvDataKey, String)
            _csvHead = New Dictionary(Of Integer, String)

            Try
                'ＣＳＶ文字列を取得
                SetCsvText()

                '自作コレクションを作成
                MakeCsvList()

                '２次元配列を作成
                MakeArrData()

                'データテーブルを作成
                _csvDataTable = CsvToDt(_csvHead, _csvArrData)

            Catch ex As Exception
                Throw New Exception(String.Empty, ex)
            End Try

        End Sub

#End Region

#Region "データ作成"

        'ＣＳＶ文字列をセット
        Private Sub SetCsvText()

            Dim sr As New System.IO.StreamReader(_CsvFileName, System.Text.Encoding.GetEncoding(strEncoding))
            Dim s As String = String.Empty

            Try
                csvText = sr.ReadToEnd()

            Catch ex As Exception
                Throw New Exception(String.Empty, ex)
            Finally
                sr.Dispose()
            End Try

        End Sub

        'ＣＳＶリストの作成
        Private Sub MakeCsvList()

            'Console.WriteLine("********** 出力開始 CsvToDictionary **********")

            Dim r As Integer = 1
            Dim c As Integer = 1
            Dim isHeadLine As Boolean = True

            '前後の改行を削除しておく
            csvText = csvText.Trim(New Char() {ControlChars.Cr, ControlChars.Lf})

            Dim csvTextLength As Integer = csvText.Length
            Dim startPos As Integer = 0
            Dim endPos As Integer = 0
            Dim field As String = ""

            Try
                Do
                    '空白を飛ばす
                    Do
                        If (csvText.Chars(startPos) = " "c) Or (csvText.Chars(startPos) = ControlChars.Tab) Then
                            startPos += 1
                        Else
                            Exit Do
                        End If

                    Loop Until startPos >= csvTextLength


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

                    'デバッグ用出力()
                    'If isHeadLine Then
                    '    Console.WriteLine("head " & "row=" & r & ":col=" & c & ":data=" & field)
                    'Else
                    '    Console.WriteLine("row=" & r & ":col=" & c & ":data=" & field)
                    'End If

                    'フィールドの追加
                    If isHeadLine Then
                        _csvHead.Add(c, Replace_CsvHeader(field))
                    Else
                        _csvAllData.Add(New CsvDataKey(r, c, _csvHead(c)), ReplaceCsvData(field))
                    End If

                    'ヘッダー列数よりデータ行の列数が多い場合
                    If Not isHeadLine Then
                        If c = _csvHead.Count Then
                            '改行まですすめる
                            While endPos < csvTextLength

                                If csvText.Chars(endPos) <> ControlChars.Lf Then
                                    endPos += 1
                                Else
                                    '改行なら抜ける
                                    Exit While
                                End If

                            End While
                        End If
                    End If

                    'csvTextLengthの最後、または
                    '改行
                    '最後の列
                    If _
                        endPos >= csvTextLength OrElse _
                        csvText.Chars(endPos) = ControlChars.Lf Then

                        'ヘッダーの列数に比べて、データ行のフィールドが少ない場合に空文字を作成
                        If Not isHeadLine Then
                            '不足フィールド数
                            Dim countDeficiency As Integer = _csvHead.Count - c

                            If countDeficiency > 0 Then
                                For i As Integer = 1 To countDeficiency
                                    c += 1
                                    '_CsvList.Add(New CsvDataKey(r, c, _csvHead(c)), "")
                                    _csvAllData.Add(New CsvDataKey(r, c, _csvHead(c)), "")
                                Next
                            End If
                        End If

                        '次の行へ
                        If Not isHeadLine Then
                            r += 1
                        End If

                        'csvTextLengthの最後ならループ終了
                        If endPos >= csvTextLength Then
                            Exit Do
                        End If

                        c = 1
                        isHeadLine = False

                    Else '同じ行でまだフィールドデータがある
                        c += 1

                    End If

                    '次のデータの開始位置
                    startPos = endPos + 1

                Loop Until False


            Catch ex As Exception
                Throw New Exception(String.Empty, ex)
            End Try


        End Sub

        '２次元配列を作成
        Private Sub MakeArrData()

            Try
                ReDim _csvArrData(CInt(_csvAllData.Count / _csvHead.Count) - 1, _csvHead.Count - 1)

                Dim nowRow As Integer = 1
                Dim pair As System.Collections.Generic.KeyValuePair(Of CsvDataKey, String)

                For Each pair In _csvAllData
                    _csvArrData(pair.Key.Row - 1, pair.Key.Col - 1) = pair.Value
                Next

            Catch ex As Exception
                Throw ex
            End Try

        End Sub

        'データテーブルを作成
        Private Function CsvToDt(ByVal csvHaed As Dictionary(Of Integer, String), ByVal arrData As String(,)) As DataTable

            Dim row As DataRow
            Dim dt As New DataTable
            Dim listHead As New List(Of String)
            Dim newListHead As New List(Of String)
            Dim col As String = String.Empty

            Try
                '重複チェック用にジェネリックリストに格納
                For Each pair As KeyValuePair(Of Integer, String) In csvHaed
                    listHead.Add(pair.Value)
                Next

                '重複をリネーム
                Dim rep As New Util.String.Repetition
                newListHead = rep.Rename(listHead, "_")

                'データテーブルの列名を追加
                For Each s As String In newListHead
                    dt.Columns.Add(s)
                Next

                'データを追加する
                For r As Integer = 0 To UBound(arrData, 1)
                    row = dt.NewRow

                    For c As Integer = 0 To UBound(arrData, 2)
                        row(c) = arrData(r, c)
                    Next

                    'データテーブルにRowを追加してRowを初期化
                    dt.Rows.Add(row)
                    row = Nothing

                Next

            Catch ex As Exception
                Throw New Exception(String.Empty, ex)
            End Try

            Return dt

        End Function

#End Region

#Region "文字列を置き換え"

        'ヘッダー文字列を置き換え
        Private Function Replace_CsvHeader(ByVal strBef As String) As String

            Dim dicBef As New Dictionary(Of String, String)
            Dim dicAft As New Dictionary(Of String, String)
            Dim strAft As String = strBef
            Dim pairBef As System.Collections.Generic.KeyValuePair(Of String, String)

            Try
                'dicBef.Add("ハイフン", "-")
                'dicAft.Add("ハイフン", "ﾊｲﾌﾝ")

                'dicBef.Add("イコール", "=")
                'dicAft.Add("イコール", "ｲｺｰﾙ")


                For Each pairBef In dicBef
                    strAft = strAft.Replace(pairBef.Value, dicAft(pairBef.Key))
                Next

            Catch ex As Exception
                Throw New Exception("ヘッダー文字列を置き換え処理", ex)
            End Try

            Return strAft

        End Function

        'データ文字列を置き換え
        Private Function ReplaceCsvData(ByVal strBef As String) As String

            Dim dicBef As New Dictionary(Of String, String)
            Dim dicAft As New Dictionary(Of String, String)
            Dim strAft As String = strBef
            Dim pairBef As System.Collections.Generic.KeyValuePair(Of String, String)

            Try
                'dicBef.Add("シングルコーテーション", "'")
                'dicAft.Add("シングルコーテーション", "ｼﾝｸﾞﾙｺｰﾃｰｼｮﾝ")

                For Each pairBef In dicBef
                    strAft = strAft.Replace(pairBef.Value, dicAft(pairBef.Key))
                Next

            Catch ex As Exception
                Throw New Exception("データ文字列を置き換え処理", ex)
            End Try

            Return strAft

        End Function

#End Region

#Region "ＣＳＶデータ取得"

        '_csvAllData
        '_csvArrData
        '_csvHead

        '■値
        '全てのＣＳＶデータを２次元配列で返す
        Public Overloads Function CsvData() As String(,)
            Return _csvArrData
        End Function

        '指定された行No、列Noの値を返す
        Public Overloads Function CsvData(ByVal r As Integer, ByVal c As Integer) As String
            Return _csvArrData(r - 1, c - 1)
        End Function

        '指定された行No、列名の値を返す
        Public Overloads Function CsvData(ByVal r As Integer, ByVal c As String) As String
            '指定列が存在しない場合は、CsvColumnNotFoundExceptionをスローする
            Return _csvArrData(r - 1, GetColumnNo(c))
        End Function

        '■ヘッダー
        '全てのＣＳＶデータを２次元配列で返す
        Public Overloads Function CsvHead() As String()

            Dim ans(_csvHead.Count - 1) As String
            Dim i As Integer

            For Each pair As KeyValuePair(Of Integer, String) In _csvHead
                ans(i) = pair.Value
                i += 1
            Next

            Return ans

        End Function

        Public Overloads Function CsvHeadName(ByVal i As Integer) As String

            Dim ans As String = String.Empty

            For Each pair As KeyValuePair(Of Integer, String) In _csvHead
                If pair.Key = i Then
                    ans = pair.Value
                    Exit For
                End If
            Next

            If ans.Equals("") Then
                Throw New CsvColumnNotFoundException("指定された列ナンバーは存在しません。")
            Else
                Return ans
            End If

        End Function

        Public Overloads Function CsvHeadNo(ByVal s As String) As Integer

            Dim ans As Integer = -1

            For Each pair As KeyValuePair(Of Integer, String) In _csvHead
                If pair.Value.Equals(s) Then
                    ans = pair.Key
                    Exit For
                End If
            Next

            If ans = -1 Then
                Throw New CsvColumnNotFoundException("指定された列名は存在しません。")
            Else
                Return ans
            End If

        End Function

        '■列データ
        Public Overloads Function GetCsvColumn(ByVal s As String, ByVal opt As CsvGetDataOption) As String()

            '同じ列名がある場合に対応して、文字列の配列を返す
            Dim arr(UBound(_csvArrData)) As String

            Try
                Dim ColNo As Integer = GetColumnNo(s)

                For r As Integer = 0 To UBound(_csvArrData, 1)
                    arr(r) = _csvArrData(r, ColNo)
                Next

                If opt = CsvGetDataOption.All Then
                    Return arr
                Else
                    Dim repetition As New Util.String.Repetition
                    Return repetition.Remove(arr)
                End If

            Catch ex As Exception
                Throw ex
            End Try

        End Function

        Public Overloads Function GetCsvColumn(ByVal i As Integer, ByVal opt As CsvGetDataOption) As String()

            '同じ列名がある場合に対応して、文字列の配列を返す
            Dim arr(UBound(_csvArrData)) As String

            Try
                For row As Integer = 0 To UBound(_csvArrData, 1)
                    arr(row) = _csvArrData(row, i - 1)
                Next

                If opt = CsvGetDataOption.All Then
                    Return arr
                Else
                    Dim repetition As New Util.String.Repetition
                    Return repetition.Remove(arr)
                End If

            Catch ex As Exception
                Throw ex
            End Try

        End Function

        '画面の処理区分
        Public Enum CsvGetDataOption
            All           '全てのデータ
            NoRepetition  '重複なしデータ
        End Enum

        '■列名から列Noを返す(同じ列名があったら若い方を返す)
        Public Function GetColumnNo(ByVal colNm As String) As Integer

            Dim ans As Integer = -1

            For Each pair As KeyValuePair(Of Integer, String) In _csvHead
                If pair.Value.Equals(colNm) Then
                    '配列はゼロ始まりのため -1 している
                    ans = pair.Key - 1
                    Exit For
                End If
            Next

            If ans = -1 Then
                Throw New CsvColumnNotFoundException("指定された列名は存在しません。")
            Else
                Return ans
            End If

        End Function

        '■各列のデータの最大文字列長さ
        Public Function GetColumnByteCount() As Integer()

            'Dim dic As New Dictionary(Of String, Integer)
            ''まずは全ての列を0にする
            'For Each pair As KeyValuePair(Of Integer, String) In _csvHead
            '    dic.Add(pair.Value, 0)
            'Next

            Dim arr(_csvHead.Count - 1) As Integer
            '0で初期化
            For c As Integer = 0 To UBound(_csvArrData, 2)
                arr(c) = 0
            Next

            Dim SJIS As System.Text.Encoding = System.Text.Encoding.GetEncoding("Shift_JIS")
            Dim temp As Integer

            For c As Integer = 0 To UBound(_csvArrData, 2)
                For r As Integer = 0 To UBound(_csvArrData, 1)
                    temp = SJIS.GetByteCount(_csvArrData(r, c))
                    If arr(c) < temp Then
                        arr(c) = temp
                    End If
                Next
            Next

            Return arr

        End Function

#End Region

    End Class

#Region "ＣＳＶデータキークラス"

    Public Class CsvDataKey

        Public Row As Integer
        Public Col As Integer
        Public ColNm As String

        'コンストラクタ
        Public Sub New(ByVal row As Integer, ByVal col As Integer, ByVal colNm As String)
            Me.Row = row
            Me.Col = col
            Me.ColNm = colNm
        End Sub

    End Class

#End Region

#Region "例外クラス"

    Public Class CsvColumnNotFoundException
        Inherits ApplicationException

        Public Sub New(ByVal msg As String)
            MyBase.New(msg)
        End Sub

    End Class

#End Region

#Region "デバッグ用でCSVデータの確認"

    Public Class CsvDataCheck

        Public Sub CheckAll(ByVal csv As CsvFromFile)

            Try
                Console.WriteLine("◆CSVファイル名")
                DebugUtil.Dw.Out(csv.CsvFileName)
                Console.WriteLine()

                Console.WriteLine("◆CSVヘッダー　全て")
                DebugUtil.Dw.Out(csv.CsvHead())
                Console.WriteLine()

                Console.WriteLine("◆CSVヘッダー　個々で指定")
                DebugUtil.Dw.ShowMemberInfo(csv.CsvHeadName(1), "CsvHeadName(1)", 0)
                DebugUtil.Dw.ShowMemberInfo(csv.CsvHeadName(2), "CsvHeadName(2)", 0)
                DebugUtil.Dw.ShowMemberInfo(csv.CsvHeadName(3), "CsvHeadName(3)", 0)
                DebugUtil.Dw.ShowMemberInfo(csv.CsvHeadNo("NO"), "CsvHeadNo(""NO"")", 0)
                DebugUtil.Dw.ShowMemberInfo(csv.CsvHeadNo("COL1"), "CsvHeadNo(""COL1"")", 0)
                DebugUtil.Dw.ShowMemberInfo(csv.CsvHeadNo("COL2"), "CsvHeadNo(""COL2"")", 0)
                Console.WriteLine()

                Console.WriteLine("◆CSVデータ　全て")
                DebugUtil.Dw.Out(csv.CsvData())
                Console.WriteLine()

                Console.WriteLine("◆CSVデータ　個々で指定")
                DebugUtil.Dw.ShowMemberInfo(csv.CsvData(1, 1), "csv.CsvData(1, 1)", 0)
                DebugUtil.Dw.ShowMemberInfo(csv.CsvData(1, "NO"), "csv.CsvData(1, 1)", 0)
                Console.WriteLine()

                Console.WriteLine("◆CSV列データ")
                DebugUtil.Dw.Out(csv.GetCsvColumn(2, CsvFromFile.CsvGetDataOption.All))
                DebugUtil.Dw.Out(csv.GetCsvColumn(2, CsvFromFile.CsvGetDataOption.NoRepetition))
                DebugUtil.Dw.Out(csv.GetCsvColumn("COL2", CsvFromFile.CsvGetDataOption.All))
                DebugUtil.Dw.Out(csv.GetCsvColumn("COL2", CsvFromFile.CsvGetDataOption.NoRepetition))
                Console.WriteLine()

                Console.WriteLine("◆CSV列の長さ最大値")
                DebugUtil.Dw.Out(csv.GetColumnByteCount)

            Catch ex As Exception
                Throw New Exception(String.Empty, ex)
            End Try

        End Sub

    End Class

#End Region

End Namespace
