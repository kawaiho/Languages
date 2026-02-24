Imports Microsoft.Office.Interop
Imports System.Runtime.InteropServices

Namespace FileUtil

    ''' <summary>
    ''' エクセルを取り込むクラス
    ''' </summary>
    ''' <remarks>
    ''' 1シートのみ対応
    ''' </remarks>
    Public Class ImportExcel

#Region "変数・プロパティ"

        Private _FileName As String = String.Empty
        Private _BeginColNo As Integer = 1
        Private _EndColNo As Integer
        Private _BeginRowNo As Integer = 2
        Private _SheetNo As Integer = 1

        Private _IsContinueToCheck As Boolean = True

        Private _Data As DataTable
        Private _Columns As List(Of ImportColumn)
        Private _ErrorItems As List(Of ImportErrorItem)

        ''' <summary>
        ''' 開始列№
        ''' </summary>
        ''' <value></value>
        ''' <returns></returns>
        ''' <remarks>デフォルトは1</remarks>
        Property BeginColNo As Integer
            Set(ByVal value As Integer)
                _BeginColNo = value
            End Set
            Get
                Return _BeginColNo
            End Get
        End Property

        ''' <summary>
        ''' 終了列№
        ''' </summary>
        ''' <value></value>
        ''' <returns></returns>
        ''' <remarks>セットされた列の数</remarks>
        ReadOnly Property EndColNo As Integer
            Get
                Return _EndColNo
            End Get
        End Property

        ''' <summary>
        ''' データ開始行№
        ''' </summary>
        ''' <value></value>
        ''' <returns></returns>
        ''' <remarks>1行目をヘッダーとみなす為、デフォルトは2</remarks>
        Property BeginRowNo As Integer
            Set(ByVal value As Integer)
                _BeginRowNo = value
            End Set
            Get
                Return _BeginRowNo
            End Get
        End Property

        ''' <summary>
        ''' 読み込み対象のシート№
        ''' </summary>
        ''' <value></value>
        ''' <returns></returns>
        ''' <remarks>デフォルトは1</remarks>
        Property SheetNo As Integer
            Set(ByVal value As Integer)
                _SheetNo = value
            End Set
            Get
                Return _SheetNo
            End Get
        End Property

        ''' <summary>
        ''' エラーが見つかった時点でチェックを終了する場合、Falseに設定します。
        ''' </summary>
        ''' <value></value>
        ''' <returns></returns>
        ''' <remarks></remarks>
        Property IsContinueToCheck As Boolean
            Set(ByVal value As Boolean)
                _IsContinueToCheck = value
            End Set
            Get
                Return _IsContinueToCheck
            End Get
        End Property

        ''' <summary>
        ''' 読み込み対象Excelファイル名（フルパス）
        ''' </summary>
        ''' <value></value>
        ''' <returns></returns>
        ''' <remarks></remarks>
        ReadOnly Property FileName() As String
            Get
                Return _FileName
            End Get
        End Property

        ''' <summary>
        ''' 読み込まれたデータ格納用データテーブル
        ''' </summary>
        ''' <value></value>
        ''' <returns></returns>
        ''' <remarks></remarks>
        ReadOnly Property Data As DataTable
            Get
                Return _Data
            End Get
        End Property

        ''' <summary>
        ''' エラーアイテム情報
        ''' </summary>
        ''' <value></value>
        ''' <returns></returns>
        ''' <remarks></remarks>
        ReadOnly Property ErrorItems As List(Of ImportErrorItem)
            Get
                Return _ErrorItems
            End Get
        End Property

#End Region

#Region "コンストラクタ"

        ''' <summary>
        ''' コンストラクタ
        ''' </summary>
        ''' <param name="fileNM">読み込み対象Excelファイル名（フルパス）</param>
        ''' <remarks></remarks>
        Public Sub New(ByVal fileNM As String)
            _FileName = fileNM
            _Columns = New List(Of ImportColumn)
        End Sub

#End Region

        ''' <summary>
        ''' ヘッダー列情報をセットする
        ''' </summary>
        ''' <param name="column"></param>
        ''' <remarks>ヘッダー列の左端から順にセットする</remarks>
        Public Sub SetColumns(ByVal column As ImportColumn)
            _Columns.Add(column)
        End Sub

        ''' <summary>
        ''' ヘッダー列情報
        ''' </summary>
        ''' <returns></returns>
        ''' <remarks></remarks>
        Public Function Columns() As List(Of ImportColumn)
            Return _Columns
        End Function


        ''' <summary>
        ''' 読み込み処理をする
        ''' </summary>
        ''' <remarks></remarks>
        Public Sub ReadExcel()

            '----------------------------------------
            ' チェック
            '----------------------------------------
            '列情報クラスがセットされているか
            If _Columns.Count = 0 Then
                Throw New ImportExcelException("列情報がセットされていません。")
            Else
                _EndColNo = _BeginColNo + _Columns.Count - 1
            End If

            'ファイルがあるか調べる
            If Not System.IO.File.Exists(_FileName) Then
                Throw New ImportExcelException(_FileName & "は存在しません。")
            End If

            ' EXCELのオブジェクト
            Dim objExcel As Excel.Application = Nothing
            Dim objWorkBook As Excel.Workbook = Nothing
            Dim objWorkSheet As Excel.Worksheet = Nothing

            '----------------------------------------
            ' 読み込み
            '----------------------------------------
            Try
                objExcel = New Excel.Application
                objWorkBook = objExcel.Workbooks.Open(_FileName)
                objWorkSheet = CType(objWorkBook.Sheets(_SheetNo), Excel.Worksheet)

                Dim r As Integer = _BeginRowNo
                Dim v As Object = Nothing
                Dim strVal As String = String.Empty
                Dim row As DataRow
                Dim col As ImportColumn = Nothing
                Dim err As ImportErrorItem = Nothing
                Dim isColVal As Boolean '同じ行で複数列の中に一つでも値があればTrue
                Dim cntErr As Integer '同じ行のエラー数

                'Decimal型のチェック用
                Dim decVal As Decimal
                Dim decLen1 As Integer
                Dim decLen2 As Integer
                Dim decTmp1 As Integer
                Dim decTmp2 As Integer

                Dim decCheck As New Util.String.Extract

                _Data = New DataTable
                _ErrorItems = New List(Of ImportErrorItem)

                'データテーブルの列作成
                For i As Integer = 0 To _Columns.Count - 1
                    _Data.Columns.Add(_Columns(i).HeaderColumnNM)
                Next

                '行数でループする
                Do
                    row = _Data.NewRow

                    '列数でループする
                    For c As Integer = _BeginColNo To _EndColNo

                        col = _Columns(c - BeginColNo)
                        v = DirectCast(objWorkSheet.Cells(r, c), Excel.Range).Value

                        If v IsNot Nothing Then
                            strVal = v.ToString
                            isColVal = True
                        End If

                        If strVal.Length = 0 AndAlso Not col.DefaultValue.Equals("") Then
                            strVal = col.DefaultValue
                        End If


                        '■いろいろなチェック
                        '必須チェック
                        If col.IsEssential AndAlso strVal.Length = 0 Then
                            ImportErrorItem.SetErrorItem(err, r, col, ImportErrorItem.ErrroKB.EssentialError)
                        End If

                        '型チェック
                        If strVal.Length > 0 Then

                            Select Case col.Type
                                Case ImportColumn.ColumnType.CharType
                                    'チェックしない
                                Case ImportColumn.ColumnType.NumberType
                                    If Not System.Text.RegularExpressions.Regex.IsMatch(strVal, KConst.Regex.NUMERIC_HALF) Then
                                        ImportErrorItem.SetErrorItem(err, r, col, ImportErrorItem.ErrroKB.TypeError)
                                    End If
                                Case ImportColumn.ColumnType.DecimalType
                                    If Not System.Text.RegularExpressions.Regex.IsMatch(strVal, KConst.Regex.DECIMAL_HALF) Then
                                        ImportErrorItem.SetErrorItem(err, r, col, ImportErrorItem.ErrroKB.TypeError)
                                    End If
                                Case ImportColumn.ColumnType.DateType
                                    If Not IsDate(strVal) Then
                                        ImportErrorItem.SetErrorItem(err, r, col, ImportErrorItem.ErrroKB.TypeError)
                                    End If
                                Case ImportColumn.ColumnType.DateTimeType
                                    If Not System.Text.RegularExpressions.Regex.IsMatch(strVal, KConst.Regex.DATETIME) Then
                                        ImportErrorItem.SetErrorItem(err, r, col, ImportErrorItem.ErrroKB.TypeError)
                                    End If
                            End Select
                        End If

                        'ByteLengthチェック
                        If strVal.Length > 0 Then
                            Select Case col.Type
                                Case ImportColumn.ColumnType.CharType, ImportColumn.ColumnType.NumberType
                                    If Util.StringInformation.GetByteLength(strVal) > col.ByteLength Then
                                        ImportErrorItem.SetErrorItem(err, r, col, ImportErrorItem.ErrroKB.ByteLengthError)
                                    End If
                                Case ImportColumn.ColumnType.DecimalType
                                    If (err Is Nothing) OrElse ((err IsNot Nothing) AndAlso (Not err.IsTypeError)) Then

                                        decVal = CDec(strVal)
                                        decCheck.GetDecimalSplit(col.ByteLength, decLen1, decLen2)
                                        decCheck.GetDecimalSplit(decVal, decTmp1, decTmp2)

                                        If (decTmp1.ToString.Length > decLen1) _
                                            OrElse
                                            (decTmp2.ToString.Length > decLen2) Then

                                            ImportErrorItem.SetErrorItem(err, r, col, ImportErrorItem.ErrroKB.ByteLengthError)
                                        End If
                                    End If

                                Case ImportColumn.ColumnType.DateType, ImportColumn.ColumnType.DateTimeType
                                    'チェックしない
                            End Select
                        End If

                        '■セット
                        'アイテム
                        row.Item(col.HeaderColumnNM) = strVal

                        'エラーアイテム
                        If err IsNot Nothing Then
                            _ErrorItems.Add(err)
                            cntErr += 1
                            'エラーがあった時点で終了
                            If Not _IsContinueToCheck Then
                                Exit Do
                            End If
                        End If

                        '初期化
                        err = Nothing
                        col = Nothing
                        strVal = ""
                    Next

                    'その行の全てのセルに値がセットされていない場合、終了
                    If Not isColVal Then
                        If cntErr > 0 Then
                            'エラーチェック対象行でない為、エラーアイテムから取り除く
                            For i As Integer = 0 To cntErr - 1
                                _ErrorItems.RemoveAt(_ErrorItems.Count - 1)
                            Next
                        End If
                        Exit Do
                    Else
                        _Data.Rows.Add(row)
                        r += 1
                        isColVal = False
                        cntErr = 0
                    End If

                Loop While (True)

            Finally
                ' EXCEL解放
                objWorkBook.Saved = True
                objWorkBook.Close(False)
                objExcel.Quit()
                Marshal.ReleaseComObject(objWorkSheet)
                Marshal.ReleaseComObject(objWorkBook)
                Marshal.ReleaseComObject(objExcel)
                objWorkSheet = Nothing
                objWorkBook = Nothing
                objExcel = Nothing
            End Try

        End Sub

        ''' <summary>
        ''' エラーメッセージのリストを返す
        ''' </summary>
        ''' <returns></returns>
        ''' <remarks>例：[行№]4 [列名]社員名 [エラーメッセージ]必須入力です </remarks>
        Public Function GetErrorMessages() As List(Of String)

            Const R As String = "[行№]"
            Const C As String = "[列名]"
            Const M As String = "[エラーメッセージ]"

            Dim msgs As New List(Of String)
            Dim msg As New StringBuilder

            For Each item As ImportErrorItem In _ErrorItems

                msg.Length = 0

                msg.Append(R & item.RowNo)
                msg.Append(" ")
                msg.Append(C & item.ColumnInfo.HeaderColumnNM)
                msg.Append(" ")

                msg.Append(M)

                If item.IsEssentialError Then
                    msg.Append(KConst.Message.InputError.MSG001)
                    msg.Append(" ")
                End If

                If item.IsTypeError Then
                    Select Case item.ColumnInfo.Type
                        Case ImportColumn.ColumnType.NumberType
                            msg.Append(KConst.Message.InputError.MSG002)
                        Case ImportColumn.ColumnType.DecimalType
                            msg.Append(KConst.Message.InputError.MSG007)
                        Case ImportColumn.ColumnType.DateType
                            msg.Append(KConst.Message.FormatError.MSG001)
                        Case ImportColumn.ColumnType.DateTimeType
                            msg.Append(KConst.Message.FormatError.MSG002)
                    End Select
                    msg.Append(" ")
                End If

                If item.IsByteLengthError Then
                    If item.ColumnInfo.Type = ImportColumn.ColumnType.DecimalType Then
                        msg.Append(String.Format(KConst.Message.InputErrorArg.MSG003, item.ColumnInfo.ByteLength.ToString))
                    Else
                        msg.Append(String.Format(KConst.Message.InputErrorArg.MSG002, item.ColumnInfo.ByteLength.ToString))
                    End If

                    msg.Append(" ")
                End If

                msgs.Add(msg.ToString)
            Next

            Return msgs

        End Function

    End Class

    Public Class ImportExcelException
        Inherits ApplicationException

        Public Sub New(ByVal Message As String)
            MyBase.New(Message)
        End Sub

    End Class


End Namespace
