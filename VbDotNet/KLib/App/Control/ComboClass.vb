Imports System.Data.SqlClient

Namespace App.Control

    ''' <summary>
    ''' コンボボックスを扱うクラス
    ''' </summary>
    ''' <remarks>
    ''' コンボボックスで必要となる３種類のデータ（index,value,display）を扱える様にしている。
    ''' データソースには、データテーブルを使用している
    ''' </remarks>
    Public Class ComboClass

        Enum コンボ追加オプション
            未選択を追加
            未選択を追加_Valueなし
            全てを追加
            追加しない
        End Enum

#Region "変数・プロパティ"

        Private Shared ReadOnly _ValueColumnName As String = "ValueMember"
        ''' <summary>
        ''' ValueMemberの列名
        ''' </summary>
        Public Shared ReadOnly Property ValueColumnName() As String
            Get
                Return _ValueColumnName
            End Get
        End Property

        Private Shared ReadOnly _DisplayColumnName As String = "DisplayMember"
        ''' <summary>
        ''' DisplayMemberの列名
        ''' </summary>
        Public Shared ReadOnly Property DisplayColumnName() As String
            Get
                Return _DisplayColumnName
            End Get
        End Property

#End Region

#Region "作成に関する処理"

        ''' <summary>
        ''' コンボボックスのセット処理
        ''' </summary>
        ''' <param name="combo">コンボボックスのオブジェクト</param>
        ''' <param name="dt">データテーブル</param>
        Public Shared Sub SetComboBox(ByVal combo As System.Windows.Forms.ComboBox, ByVal dt As DataTable)

            Try
                With combo

                    'ComboBox のスタイルを指定します(変更不可になる)
                    .DropDownStyle = ComboBoxStyle.DropDownList

                    'コンボボックスにデータをセット
                    .ValueMember = dt.Columns(_ValueColumnName).ColumnName()
                    .DisplayMember = dt.Columns(_DisplayColumnName).ColumnName()
                    .DataSource = dt

                End With

            Catch ex As Exception
                Throw ex
            End Try

        End Sub

        ''' <summary>
        ''' セットされているかどうか
        ''' </summary>
        ''' <param name="combo">コンボボックスObject</param>
        ''' <returns>セット済みならtrue</returns>
        Public Shared Function GetHasSetted(ByVal combo As ComboBox) As Boolean

            With combo
                If .DataSource Is Nothing Then
                    Return False
                End If

                If .DisplayMember.Equals("") Then
                    Return False
                End If

                If .ValueMember.Equals("") Then
                    Return False
                End If

                Return True

            End With

        End Function

        ''' <summary>
        ''' データテーブルにコンボボックス用の列を追加
        ''' </summary>
        ''' <param name="dt">データテーブル</param>
        Public Shared Sub SetColumn(ByRef dt As DataTable)

            Dim dc As DataColumn
            dc = New DataColumn
            dc.ColumnName = _ValueColumnName
            dt.Columns.Add(dc)
            dc = New DataColumn
            dc.ColumnName = _DisplayColumnName
            dt.Columns.Add(dc)

        End Sub

        ''' <summary>
        ''' データテーブルに未選択行を追加
        ''' </summary>
        ''' <param name="dt">データテーブル</param>
        ''' <param name="isVal">未選択のValueの有無</param>
        Public Shared Sub AddUnselect(ByRef dt As DataTable, ByVal isVal As Boolean)

            Dim row As DataRow
            row = dt.NewRow

            If isVal Then
                row.Item(_ValueColumnName) = "none"
            Else
                row.Item(_ValueColumnName) = ""
            End If
            row.Item(_DisplayColumnName) = "未選択"

            dt.Rows.InsertAt(row, 0)

        End Sub

        ''' <summary>
        ''' データテーブルに全て行を追加
        ''' </summary>
        ''' <param name="dt">データテーブル</param>
        Public Shared Sub AddAll(ByRef dt As DataTable)

            Dim row As DataRow
            row = dt.NewRow

            row.Item(_ValueColumnName) = "all"
            row.Item(_DisplayColumnName) = "全て"

            dt.Rows.InsertAt(row, 0)

        End Sub

        Public Shared Sub AddComboOption(ByVal opt As コンボ追加オプション, ByVal dt As DataTable)

            Select Case opt
                Case コンボ追加オプション.全てを追加
                    App.Control.ComboClass.AddAll(dt)
                Case コンボ追加オプション.未選択を追加
                    App.Control.ComboClass.AddUnselect(dt, True)
                Case コンボ追加オプション.未選択を追加_Valueなし
                    App.Control.ComboClass.AddUnselect(dt, False)
            End Select

        End Sub

#End Region

#Region "値の取得"

        ''' <summary>
        ''' インデックス ⇒ コード(Value)(存在しなければ空文字を返す)
        ''' </summary>
        ''' <param name="combo">コンボボックスObject</param>
        ''' <param name="index">何番目か</param>
        ''' <returns>コード(Value)を返す</returns>
        Public Shared Function GetValueByIndex(ByVal combo As ComboBox, ByVal index As Integer) As String

            Try
                Dim nameVal As String = combo.ValueMember
                Dim nameDis As String = combo.DisplayMember

                Dim dt As New DataTable
                dt = DirectCast(combo.DataSource, DataTable)

                Return dt.Rows(index)(nameVal).ToString

            Catch ex As Exception
                Return ""
            End Try

        End Function

        ''' <summary>
        ''' 表示値(diaplay) ⇒ コード(Value)(存在しなければ空文字を返す)
        ''' </summary>
        ''' <param name="combo">コンボボックスObject</param>
        ''' <param name="display">表示している値</param>
        ''' <returns>コード(Value)を返す</returns>
        Public Shared Function GetValueByDisplay(ByVal combo As ComboBox, ByVal display As String) As String

            Try
                Dim cmbData As New ComboData(ComboKeyOption.display, display)

                If GetData(combo, cmbData) Then
                    Return cmbData.value
                Else
                    Return ""
                End If

            Catch ex As Exception
                Throw ex
            End Try

        End Function

        ''' <summary>
        ''' インデックス ⇒ 表示値(diaplay)(存在しなければ空文字を返す)
        ''' </summary>
        ''' <param name="combo">コンボボックスObject</param>
        ''' <param name="index">何番目か</param>
        ''' <returns>コード(Value)を返す</returns>
        Public Shared Function GetDisplayByIndex(ByVal combo As ComboBox, ByVal index As Integer) As String

            Try
                Dim nameVal As String = combo.ValueMember
                Dim nameDis As String = combo.DisplayMember

                Dim dt As New DataTable
                dt = DirectCast(combo.DataSource, DataTable)

                Return dt.Rows(index)(nameDis).ToString

            Catch ex As Exception
                Return ""
            End Try

        End Function

        ''' <summary>
        ''' コード(Value) ⇒ 表示値(display)(存在しなければ空文字を返す)
        ''' </summary>
        ''' <param name="combo">コンボボックスObject</param>
        ''' <param name="value">コード(Value)</param>
        ''' <returns>表示値(display)を返す</returns>
        Public Shared Function GetDisplayByValue(ByVal combo As ComboBox, ByVal value As String) As String

            Try
                Dim cmbData As New ComboData(ComboKeyOption.value, value)

                If GetData(combo, cmbData) Then
                    Return cmbData.display
                Else
                    Return ""
                End If

            Catch ex As Exception
                Throw ex
            End Try

        End Function

        ''' <summary>
        ''' コード(Value) ⇒ インデックス(存在しなければ-1を返す)
        ''' </summary>
        ''' <param name="combo">コンボボックスObject</param>
        ''' <param name="value">コード(Value)</param>
        ''' <returns>Indexを返す</returns>
        Public Shared Function GetIndexByValue(ByVal combo As ComboBox, ByVal value As String) As Integer

            Try
                Dim cmbData As New ComboData(ComboKeyOption.value, value)

                If GetData(combo, cmbData) Then
                    Return cmbData.index
                Else
                    Return -1
                End If

            Catch ex As Exception
                Throw ex
            End Try

        End Function

        ''' <summary>
        ''' 表示値(display) ⇒ インデックス(存在しなければ-1を返す)
        ''' </summary>
        ''' <param name="combo">コンボボックスObject</param>
        ''' <param name="display">表示値(display)</param>
        ''' <returns>Indexを返す</returns>
        Public Shared Function GetIndexByDisplay(ByVal combo As ComboBox, ByVal display As String) As Integer

            Try
                Dim cmbData As New ComboData(ComboKeyOption.display, display)

                If GetData(combo, cmbData) Then
                    Return cmbData.index
                Else
                    Return -1
                End If

            Catch ex As Exception
                Throw ex
            End Try

        End Function

#End Region

#Region "その他"

        ''' <summary>
        ''' 選択の変更（なければ選択を変えないでfalseを返す）
        ''' </summary>
        ''' <param name="combo">コンボボックスObject</param>
        ''' <returns>指定値があって変更できたらtrue</returns>
        Public Shared Function ChangeSelected(ByVal combo As ComboBox, ByVal opt As ComboKeyOption, ByVal key As Object) As Boolean

            Dim cmbData As ComboData
            Dim dt As New DataTable
            dt = DirectCast(combo.DataSource, DataTable)

            Dim selIndex As Integer = combo.SelectedIndex

            Select Case opt
                Case ComboKeyOption.value
                    cmbData = New ComboData(ComboKeyOption.value, key)
                    If GetData(combo, cmbData) Then
                        combo.SelectedIndex = cmbData.index
                        Return True
                    End If

                Case ComboKeyOption.display
                    cmbData = New ComboData(ComboKeyOption.display, key)
                    If GetData(combo, cmbData) Then
                        combo.SelectedIndex = cmbData.index
                        Return True
                    End If

                Case ComboKeyOption.index
                    Try
                        combo.SelectedIndex = CInt(key)
                        Return True
                    Catch ex As Exception

                    End Try

            End Select

            '一応戻しておく
            combo.SelectedIndex = selIndex
            Return False

        End Function

        ''' <summary>
        ''' 全てのコード(Value)を取得する（カンマ区切り）
        ''' </summary>
        ''' <param name="combo">コンボボックスObject</param>
        ''' <returns>全てのコード(Value)をカンマ区切りして返す</returns>
        Public Shared Function GetAllValue(ByVal combo As ComboBox) As String

            Try
                Dim sbCode As New StringBuilder

                Dim nameVal As String = combo.ValueMember
                Dim dt As New DataTable
                Dim newInt As Integer

                dt = DirectCast(combo.DataSource, DataTable)

                For i As Integer = 0 To dt.Rows.Count - 1

                    '数値の場合のみ追加する
                    If Integer.TryParse(dt.Rows(i).Item(nameVal).ToString, newInt) Then

                        '先頭の場合は不要
                        If sbCode.Length > 0 Then
                            sbCode.Append(",")
                        End If

                        sbCode.Append(newInt)
                    End If

                Next

                Return sbCode.ToString()

            Catch ex As Exception
                Throw ex
            End Try

        End Function

        ''' <summary>
        ''' デバッグ用のコンボボックスの値チェック
        ''' </summary>
        ''' <param name="combo">コンボボックスのオブジェクト</param>
        Public Shared Sub CheckCombo(ByVal combo As ComboBox)

            Console.WriteLine("■選択アイテム")
            'インデックス(表示順のN-1番目)
            Console.WriteLine("SelectedIndex：" & combo.SelectedIndex.ToString())
            'Code
            Console.WriteLine("SelectedValue：" & combo.SelectedValue.ToString())
            '表示しているテキスト(Name)
            Console.WriteLine("Text         ：" & combo.Text)
            'データソースのタイプ
            Console.WriteLine("SelectedItem ：" & combo.SelectedItem.ToString())

            Console.WriteLine("■保持データ")
            Console.WriteLine("コンボボックス名　　　　　  ：" & combo.Name)
            Console.WriteLine("コンボボックスのアイテム数  ：" & combo.Items.Count)
            Console.WriteLine("コンボボックス DisplayMember：" & combo.DisplayMember)
            Console.WriteLine("コンボボックス ValueMember  ：" & combo.ValueMember)
            Console.WriteLine("コンボボックス DataSource   ：" & combo.DataSource.ToString)

            Console.WriteLine("■保持データ詳細")

            Dim obj As Object = combo.DataSource.GetType()
            Dim dt As New DataTable

            dt = CType(combo.DataSource, DataTable)

            For i As Integer = 0 To combo.Items.Count - 1
                Console.WriteLine("コンボボックスの値：" _
                & i & ", " _
                & dt.Rows(i).Item(0).ToString() & ", " _
                & dt.Rows(i).Item(1).ToString())
            Next

        End Sub

#End Region

#Region "private関数"

        '指定された値の全ての値を返す
        Private Shared Function GetData(ByVal c As ComboBox, ByRef comboData As ComboData) As Boolean

            Try

                Dim nameVal As String = c.ValueMember
                Dim nameDis As String = c.DisplayMember

                Dim dt As New DataTable
                dt = DirectCast(c.DataSource, DataTable)

                Select Case comboData.comboKeyOption
                    Case ComboKeyOption.index
                        'indexが指定されている場合
                        comboData.value = dt.Rows(comboData.index)(nameVal).ToString
                        comboData.display = dt.Rows(comboData.index)(nameDis).ToString

                        Return True

                    Case ComboKeyOption.value
                        'valueが指定されている場合
                        For i As Integer = 0 To dt.Rows.Count - 1
                            If comboData.value.Equals(dt.Rows(i)(nameVal)) Then

                                comboData.display = dt.Rows(i)(nameDis).ToString
                                comboData.index = i

                                Return True

                            End If
                        Next

                    Case ComboKeyOption.display
                        'displayが指定されている場合
                        For i As Integer = 0 To dt.Rows.Count - 1
                            If comboData.display.Equals(dt.Rows(i)(nameDis)) Then

                                comboData.value = dt.Rows(i)(nameVal).ToString
                                comboData.index = i

                                Return True

                            End If
                        Next

                End Select

                Return False

            Catch ex As Exception
                Throw ex
            End Try

        End Function

#End Region

    End Class

End Namespace