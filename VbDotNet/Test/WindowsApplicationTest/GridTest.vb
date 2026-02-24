Imports System.Text

''' <summary>
''' データグリッドビューのテストフォーム
''' </summary>
''' <remarks>
''' ・グリッド内での編集不可のタイプ
''' ・選択行が変更
''' 
''' 
''' 
''' </remarks>
Public Class GridTestForm

#Region "定数"

    Private COL_EDITMODE As String = "updMode"
    Private COL_ROWSTATE As String = "rowState"
    Private COL_ID As String = "id"
    Private COL_CODE As String = "code"
    Private COL_NAME As String = "name"

#End Region

#Region "変数"

    Private Const NONE As String = ""
    Private Const UPD As String = "更新"
    Private Const INS As String = "新規"
    Private Const DEL As String = "削除"

    Private Enum editMode
        None = 1
        Upd = 2
        Ins = 3
        Del = 4
        Undo = 5
    End Enum

#End Region

#Region "変数"

    Private preId As String = String.Empty
    Private preCode As String = String.Empty
    Private preName As String = String.Empty
    Private preSelectedId As String = String.Empty

#End Region

#Region "フォーム　動作イベント"

    Private Sub GridTestForm_Load(sender As System.Object, e As System.EventArgs) Handles MyBase.Load
        debugWriteLineExt("GridTestForm_Load ●")
        settingGrid(Me.DataGridView1)
        setFormMode(formMode.ini)
    End Sub

    Private Sub GridTestForm_Activated(sender As System.Object, e As System.EventArgs) Handles MyBase.Activated
        debugWriteLineExt("GridTestForm_Activated")
    End Sub

#End Region

#Region "グリッド　マウスイベント"
    Private Sub DataGridView1_ColumnHeaderMouseClick(sender As System.Object, e As System.Windows.Forms.DataGridViewCellMouseEventArgs) Handles DataGridView1.ColumnHeaderMouseClick
        debugWriteLineExt("グリッド DataGridView1_ColumnHeaderMouseClick")
    End Sub
#End Region

#Region "グリッド　アクションイベント"

    Private Sub DataGridView1_SelectionChanged(sender As System.Object, e As System.EventArgs) Handles DataGridView1.SelectionChanged
        debugWriteLineExt("グリッド DataGridView1_SelectionChanged ▽")

        rowToEdtiCtl(Me.DataGridView1)
        setPreText()
        'Me.codeTextBox.Focus()
        debugWriteLineExt("グリッド DataGridView1_SelectionChanged △")
    End Sub

#End Region

#Region "グリッド　データイベント"

    Private Sub DataGridView1_DataBindingComplete(sender As System.Object, e As System.Windows.Forms.DataGridViewBindingCompleteEventArgs) Handles DataGridView1.DataBindingComplete
        debugWriteLineExt("グリッド DataGridView1_DataBindingComplete")
    End Sub

    Private Sub DataGridView1_SortCompare(sender As System.Object, e As System.Windows.Forms.DataGridViewSortCompareEventArgs) Handles DataGridView1.SortCompare
        debugWriteLineExt("グリッド DataGridView1_SortCompare")
    End Sub

    Private Sub DataGridView1_Sorted(sender As System.Object, e As System.EventArgs) Handles DataGridView1.Sorted
        debugWriteLineExt("グリッド DataGridView1_Sorted ▽")

        If SelectGridRow(Me.DataGridView1, COL_ID, preSelectedId) Then
            Me.DataGridView1.FirstDisplayedScrollingRowIndex = Me.DataGridView1.SelectedRows(0).Index
        End If

        debugWriteLineExt("グリッド DataGridView1_Sorted △")
    End Sub

#End Region

#Region "グリッド　プロパティ変更イベント"

    Private Sub DataGridView1_BindingContextChanged(sender As System.Object, e As System.EventArgs) Handles DataGridView1.BindingContextChanged
        debugWriteLineExt("グリッド DataGridView1_BindingContextChanged")
    End Sub

#End Region

#Region "グリッド　動作イベント"

    Private Sub DataGridView1_ColumnSortModeChanged(sender As System.Object, e As System.Windows.Forms.DataGridViewColumnEventArgs) Handles DataGridView1.ColumnSortModeChanged
        debugWriteLineExt("グリッド DataGridView1_ColumnSortModeChanged")
    End Sub

#End Region

#Region "グリッド　フォーカスイベント"

    ' ---------------------------------
    ' セルイベント
    ' ---------------------------------
    Private Sub DataGridView1_CellEnter(sender As System.Object, e As System.Windows.Forms.DataGridViewCellEventArgs) Handles DataGridView1.CellEnter
        debugWriteLineExt("セル　　 DataGridView1_CellEnter")
    End Sub

    Private Sub DataGridView1_CellLeave(sender As System.Object, e As System.Windows.Forms.DataGridViewCellEventArgs) Handles DataGridView1.CellLeave
        debugWriteLineExt("セル　　 DataGridView1_CellLeave")
    End Sub

    Private Sub DataGridView1_CellValidating(sender As System.Object, e As System.Windows.Forms.DataGridViewCellValidatingEventArgs) Handles DataGridView1.CellValidating
        debugWriteLineExt("セル　　 DataGridView1_CellValidating")
    End Sub

    Private Sub DataGridView1_CellValidated(sender As System.Object, e As System.Windows.Forms.DataGridViewCellEventArgs) Handles DataGridView1.CellValidated
        debugWriteLineExt("セル　　 DataGridView1_CellValidated")
    End Sub

    ' ---------------------------------
    ' グリッドイベント
    ' ---------------------------------
    Private Sub DataGridView1_Enter(sender As System.Object, e As System.EventArgs) Handles DataGridView1.Enter
        debugWriteLineExt("グリッド DataGridView1_Enter")
    End Sub

    Private Sub DataGridView1_Leave(sender As System.Object, e As System.EventArgs) Handles DataGridView1.Leave
        debugWriteLineExt("グリッド DataGridView1_Leave")
    End Sub

    Private Sub DataGridView1_Validating(sender As System.Object, e As System.ComponentModel.CancelEventArgs) Handles DataGridView1.Validating
        debugWriteLineExt("グリッド DataGridView1_Validating ▽")
        debugWriteLineExt("グリッド DataGridView1_Validating △")
    End Sub

    ' ---------------------------------
    ' グリッド行イベント
    ' ---------------------------------
    Private Sub DataGridView1_RowEnter(sender As System.Object, e As System.Windows.Forms.DataGridViewCellEventArgs) Handles DataGridView1.RowEnter
        debugWriteLineExt("行　　　 DataGridView1_RowEnter")
    End Sub

    Private Sub DataGridView1_RowLeave(sender As System.Object, e As System.Windows.Forms.DataGridViewCellEventArgs) Handles DataGridView1.RowLeave
        debugWriteLineExt("行　　　 DataGridView1_RowLeave")
    End Sub

    Private Sub DataGridView1_RowValidating(sender As System.Object, e As System.Windows.Forms.DataGridViewCellCancelEventArgs) Handles DataGridView1.RowValidating
        debugWriteLineExt("行　　　 DataGridView1_RowValidating ▽")

        If (isEditing()) Then
            Dim dr As DialogResult = MessageBox.Show("編集データが破棄されてもよろしいですか？", "確認", MessageBoxButtons.OKCancel)
            If dr <> Windows.Forms.DialogResult.OK Then
                e.Cancel = True
                Return
            End If
        End If

        preSelectedId = Me.idTextBox.Text

        debugWriteLineExt("行　　　 DataGridView1_RowValidating △")
    End Sub

    Private Sub DataGridView1_RowValidated(sender As System.Object, e As System.Windows.Forms.DataGridViewCellEventArgs) Handles DataGridView1.RowValidated
        debugWriteLineExt("行　　　 DataGridView1_RowValidated")
    End Sub

    Private Sub DataGridView1_Validated(sender As System.Object, e As System.EventArgs) Handles DataGridView1.Validated
        debugWriteLineExt("行　　　 DataGridView1_Validated")
    End Sub


#End Region

#Region "ボタンイベント"

    Private Sub searchButton_Click(sender As System.Object, e As System.EventArgs) Handles searchButton.Click
        debugWriteLineExt("searchButton_Click ▽")

        Try
            setFormMode(formMode.executeing)

            'If (isEditing()) Then
            '    Dim dr As DialogResult = MessageBox.Show("編集データが破棄されてもよろしいですか？", "確認", MessageBoxButtons.OKCancel)
            '    If dr <> Windows.Forms.DialogResult.OK Then
            '        setFormMode(formMode.ini)
            '        Return
            '    End If
            'End If

            Dim dt As DataTable = makeSampleDataTable()

            If dt IsNot Nothing AndAlso dt.Rows.Count > 0 Then
                Me.DataGridView1.DataSource = dt
                setFormMode(formMode.edit)
                'Me.DataGridView1.Focus()
                'Me.DataGridView1.Rows(0).Selected = True
                'rowToEdtiCtl(Me.DataGridView1)
                'setPreText()
                SelectGridRow(Me.DataGridView1, Me.DataGridView1.Rows(0))
            Else
                setFormMode(formMode.ini)
            End If

        Catch ex As Exception
            setFormMode(formMode.ini)
        End Try

        debugWriteLineExt("searchButton_Click △")
    End Sub

    Private Sub clearButton_Click(sender As System.Object, e As System.EventArgs) Handles clearButton.Click
        debugWriteLineExt("clearButton_Click ▽")

        If (isEditing()) Then
            Dim dr As DialogResult = MessageBox.Show("編集データが破棄されてもよろしいですか？", "確認", MessageBoxButtons.OKCancel)
            If dr <> Windows.Forms.DialogResult.OK Then
                setFormMode(formMode.edit)
                Return
            End If
        End If

        clearControl(clearOption.All)

        setFormMode(formMode.ini)

        debugWriteLineExt("clearButton_Click △")
    End Sub

    Private Sub registerButton_Click(sender As System.Object, e As System.EventArgs) Handles registerButton.Click
        debugWriteLineExt("registerButton_Click ▽")
        debugWriteLineExt("registerButton_Click △")
    End Sub

    Private Sub closeButton_Click(sender As System.Object, e As System.EventArgs) Handles closeButton.Click
        debugWriteLineExt("closeButton_Click ▽")

        If (isEditing()) Then
            Dim dr As DialogResult = MessageBox.Show("編集データが破棄されてもよろしいですか？", "確認", MessageBoxButtons.OKCancel)
            If dr <> Windows.Forms.DialogResult.OK Then
                Return
            End If
        End If

        Me.Close()
        debugWriteLineExt("closeButton_Click △")
    End Sub

    Private Sub gridSettingButton_Click(sender As System.Object, e As System.EventArgs) Handles gridSettingButton.Click
        debugWriteLineExt("gridSettingButton_Click ▽")
        settingGrid(Me.DataGridView1)
        'debugGridValue(Me.DataGridView1)
        debugWriteLineExt("gridSettingButton_Click △")
    End Sub

    Private Sub checkButton_Click(sender As System.Object, e As System.EventArgs) Handles checkButton.Click
        debugWriteLineExt("デバッグ用 gridSettingButton_Click ▽")
        debugWriteLineExt(Me.preId)
        debugWriteLineExt(Me.preCode)
        debugWriteLineExt(Me.preName)
        debugWriteLineExt(Me.DataGridView1.SelectedRows(0).Index.ToString())

        debugWriteLineExt("デバッグ用 gridSettingButton_Click △")
    End Sub

    Private Sub reflectButton_Click(sender As System.Object, e As System.EventArgs) Handles reflectButton.Click
        If isEditing() Then
            ctlValueToRow(editMode.Upd)
            setPreText()
        End If
    End Sub

    Private Sub deleteButton_Click(sender As System.Object, e As System.EventArgs) Handles deleteButton.Click
        ctlValueToRow(editMode.Del)
        rowToEdtiCtl(Me.DataGridView1)
        setPreText()
    End Sub

    Private Sub undoRowButton_Click(sender As System.Object, e As System.EventArgs) Handles undoRowButton.Click
        ctlValueToRow(editMode.Undo)
        rowToEdtiCtl(Me.DataGridView1)
        setPreText()
    End Sub

#End Region

#Region "privateメソッド"

    Private Enum formMode
        ini = 1
        edit = 2
        executeing = 9
    End Enum

    Private Sub setFormMode(ByVal mode As formMode)

        If mode = formMode.ini Then
            Me.headerGroupBox.Enabled = True
            Me.bodyGroupBox.Enabled = False
            Me.tailGroupBox.Enabled = True

            Me.clearButton.Enabled = True
            Me.registerButton.Enabled = False
            Me.closeButton.Enabled = True

        ElseIf mode = formMode.edit Then
            Me.headerGroupBox.Enabled = False
            Me.bodyGroupBox.Enabled = True
            Me.tailGroupBox.Enabled = True

            Me.clearButton.Enabled = True
            Me.registerButton.Enabled = True
            Me.closeButton.Enabled = True

        ElseIf mode = formMode.executeing Then
            Me.headerGroupBox.Enabled = False
            Me.bodyGroupBox.Enabled = False
            Me.tailGroupBox.Enabled = False
        End If

    End Sub

    Private Sub settingGrid(ByVal dgv As DataGridView)

        ' グリッドの設定
        dgv.MultiSelect = False
        dgv.SelectionMode = DataGridViewSelectionMode.FullRowSelect
        dgv.ScrollBars = ScrollBars.Both
        'dgv.AutoGenerateColumns = False

        '' 列の設定
        'dgv.Columns.Add(GetGridColumn(COL_ID, "ID", 50, GetType(System.Int32)))
        'dgv.Columns.Add(GetGridColumn(COL_CODE, "コード", 50, GetType(System.String)))
        'dgv.Columns.Add(GetGridColumn(COL_NAME, "名称", 150, GetType(System.String)))

    End Sub

    Private Function GetGridColumn(ByVal dataPropertyName As String, ByVal headerText As String, ByVal width As Integer, ByVal valueType As System.Type) As DataGridViewColumn

        Dim dgvc As New DataGridViewColumn
        dgvc.Name = dataPropertyName
        dgvc.DataPropertyName = dataPropertyName
        dgvc.HeaderText = headerText
        dgvc.Width = width
        ''dgvc.ValueType = valueType
        'dgvc.CellType = valueType

        Return dgvc

    End Function

    Private Function rowToEdtiCtl(ByVal dgv As DataGridView) As Boolean

        Dim res As Boolean = False

        If dgv.SelectedRows.Count > 0 Then
            Dim dr As DataRow = GetSelectedDataRow(dgv)
            If dr IsNot Nothing Then

                Me.codeTextBox.Enabled = True
                Me.nameTextBox.Enabled = True
                Me.deleteButton.Enabled = True
                Me.undoRowButton.Enabled = False

                Select Case DBColToString(dr(COL_EDITMODE))
                    Case DEL
                        Me.idTextBox.Text = DBColToString(dr(COL_ID))
                        Me.codeTextBox.Text = DBColToString(dr(COL_CODE))
                        Me.nameTextBox.Text = DBColToString(dr(COL_NAME))
                        Me.codeTextBox.Enabled = False
                        Me.nameTextBox.Enabled = False
                        Me.deleteButton.Enabled = False
                        Me.undoRowButton.Enabled = True

                    Case UPD
                        Me.idTextBox.Text = DBColToString(dr(COL_ID))
                        Me.codeTextBox.Text = DBColToString(dr(COL_CODE))
                        Me.nameTextBox.Text = DBColToString(dr(COL_NAME))
                        Me.undoRowButton.Enabled = True
                    Case NONE
                        Me.idTextBox.Text = DBColToString(dr(COL_ID))
                        Me.codeTextBox.Text = DBColToString(dr(COL_CODE))
                        Me.nameTextBox.Text = DBColToString(dr(COL_NAME))
                    Case INS

                End Select


                res = True
            End If
        End If

        Return res

    End Function

    Private Sub ctlValueToRow(ByVal mode As editMode)

        Dim dr As DataRow = GetSelectedDataRow(Me.DataGridView1)
        If dr IsNot Nothing Then
            Select Case mode
                Case editMode.Upd
                    dr.Item(COL_EDITMODE) = UPD
                    dr.Item(COL_CODE) = Me.codeTextBox.Text
                    dr.Item(COL_NAME) = Me.nameTextBox.Text
                    'dr.EndEdit()
                Case editMode.Ins
                    dr.Item(COL_EDITMODE) = INS
                Case editMode.Del
                    dr.Item(COL_EDITMODE) = DEL
                Case editMode.Undo
                    dr.Item(COL_CODE) = dr(COL_CODE, DataRowVersion.Original)
                    dr.Item(COL_NAME) = dr(COL_NAME, DataRowVersion.Original)
                    dr.Item(COL_EDITMODE) = NONE
            End Select

            Select Case dr.RowState
                Case DataRowState.Added
                    dr.Item(COL_ROWSTATE) = DataRowState.Added.ToString()
                Case DataRowState.Modified
                    dr.Item(COL_ROWSTATE) = DataRowState.Modified.ToString()
                Case DataRowState.Deleted
                    dr.Item(COL_ROWSTATE) = DataRowState.Deleted.ToString()
                Case DataRowState.Detached
                    dr.Item(COL_ROWSTATE) = DataRowState.Detached.ToString()
                Case DataRowState.Unchanged
                    dr.Item(COL_ROWSTATE) = DataRowState.Unchanged.ToString()

            End Select

            'dr.AcceptChanges()

        End If

    End Sub

    Private Enum clearOption
        All = 1
        EditControl = 2
    End Enum

    Private Sub clearControl(ByVal opt As clearOption)

        If opt = clearOption.All Then
            Me.DataGridView1.DataSource = Nothing
        End If

        Me.idTextBox.Text = String.Empty
        Me.codeTextBox.Text = String.Empty
        Me.nameTextBox.Text = String.Empty
        Me.preId = String.Empty
        Me.preCode = String.Empty
        Me.preName = String.Empty

    End Sub

    Private Sub setPreText()
        Me.preId = Me.idTextBox.Text
        Me.preCode = Me.codeTextBox.Text
        Me.preName = Me.nameTextBox.Text
    End Sub

    Private Function isEditing() As Boolean
        If Not codeTextBox.Text.Equals(Me.preCode.ToString) Then
            Return True
        End If
        If Not nameTextBox.Text.Equals(Me.preName) Then
            Return True
        End If

        Return False

    End Function

#End Region

#Region "Public Shared メソッド"

    Public Shared Function DBColToString(ByVal obj As Object) As String

        Dim res As String = String.Empty

        If (obj IsNot Nothing) AndAlso (obj IsNot DBNull.Value) Then
            res = obj.ToString
        End If

        Return res

    End Function

    Public Shared Function GetSelectedDataRow(ByVal dgv As DataGridView) As DataRow

        Dim dr As DataRow = Nothing

        If dgv.SelectedRows.Count > 0 Then
            Dim drv As DataRowView = CType(dgv.SelectedRows(0).DataBoundItem, DataRowView)
            dr = drv.Row
        End If

        Return dr

    End Function

    Public Shared Sub SelectGridRow(ByVal dgv As DataGridView, ByVal gridRow As DataGridViewRow)
        dgv.ClearSelection()
        gridRow.Selected = True
    End Sub

    Public Shared Function SelectGridRow(ByVal dgv As DataGridView, ByVal colName As String, ByVal dataRowId As String) As Boolean
        dgv.ClearSelection()
        For Each gridRow As DataGridViewRow In dgv.Rows
            If gridRow.Cells(colName).Value.ToString = dataRowId Then
                gridRow.Selected = True
                Return True
            End If
        Next

        Return False
    End Function


    'Public Shared Function GetDataRowByDataGridViewRowIdx(ByVal dgv As DataGridView, ByVal gridRowIndex As Integer) As DataRow
    '    Try
    '        If dgv.Rows(gridRowIndex).DataBoundItem Is Nothing Then
    '            Return Nothing
    '        End If
    '    Catch ex As IndexOutOfRangeException
    '        Return Nothing
    '    End Try

    '    Dim Dr As DataRow
    '    Dim Drv As DataRowView = CType(dgv.Rows(gridRowIndex).DataBoundItem, System.Data.DataRowView)
    '    Dr = CType(Drv.Row, System.Data.DataRow)

    '    Return Dr
    'End Function

    'Public Shared Sub SelectGridRow(ByVal dgv As DataGridView, ByVal gridRowIndex As Integer)
    '    dgv.ClearSelection()
    '    dgv.Rows(gridRowIndex).Selected = True
    'End Sub

#End Region

#Region "デバッグ支援メソッド"

    Private Sub debugGridValue(ByVal dgv As DataGridView)

        Dim cols As DataGridViewColumnCollection = dgv.Columns

    End Sub

    Private Sub debugWriteLineExt(ByVal disp As String)

        Try
            Dim sb As New StringBuilder
            sb.Append(disp)
            If Me.ActiveControl Is Nothing Then
                sb.AppendFormat(", ac:{0}", "Nothing")
            Else
                sb.AppendFormat(", ac:{0}", Me.ActiveControl.Name)
            End If
            'sb.AppendFormat("（{0}）", Me.DataGridView1.Focused)
            'sb.AppendFormat("（{0}）", Me.DataGridView1.SelectedRows.Count)
            sb.AppendFormat(", id:{0}", Me.idTextBox.Text)
            'sb.AppendFormat(", SelectedCells.Count:{0}", Me.DataGridView1.SelectedCells.Count)
            sb.AppendFormat(", isEditing:{0}", Me.isEditing)

            Debug.WriteLine(sb.ToString())
        Catch ex As Exception
            MessageBox.Show(ex.Message)
        End Try


    End Sub

    Private Function makeSampleDataTable() As DataTable

        Dim dt As New DataTable
        Dim dc As New DataColumn

        dt.Columns.Add(COL_EDITMODE, GetType(String))
        dt.Columns.Add(COL_ROWSTATE, GetType(String))

        dt.Columns.Add(COL_ID, GetType(Integer))
        dt.Columns.Add(COL_CODE, GetType(String))
        dt.Columns.Add(COL_NAME, GetType(String))

        Dim row As DataRow
        Dim r As New System.Random(1000)

        For i As Integer = 1 To 200
            row = dt.NewRow
            row.Item(COL_EDITMODE) = NONE
            row.Item(COL_ID) = i
            row.Item(COL_CODE) = r.Next(1, 1000)
            row.Item(COL_NAME) = i & "の名称"
            dt.Rows.Add(row)
        Next

        dt.AcceptChanges()

        For Each dr As DataRow In dt.Rows
            dr.Item(COL_ROWSTATE) = dr.RowState.ToString
        Next

        Return dt

    End Function

#End Region


End Class