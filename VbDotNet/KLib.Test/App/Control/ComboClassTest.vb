Imports KLib.App.Control.ComboClass

Public Class ComboClassTest

    Private Sub Form1_Load(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles MyBase.Load

        SetCombo()

    End Sub

    Private Sub SetCombo()

        Dim comboBox As ComboBox = Nothing
        Dim dt As DataTable = Nothing

        Try
            'コンボボックス１
            comboBox = Me.cboCd_ku

            'データベースから取得するなら以下のようなSQL文にする
            'dt = GetDataTable("SELECT 統合コード AS ValueMember,会社名 AS DisplayMember FROM 会社マスタ")
            dt = KLib.DebugUtil.MakeData.DataTableForComboBox
            AddComboOption(コンボ追加オプション.追加しない, dt)

            If dt IsNot Nothing Then
                SetComboBox(comboBox, dt)
            End If

            'コンボボックス２
            comboBox = Me.cboCd_ku2
            dt = KLib.DebugUtil.MakeData.DataTableForComboBox
            AddComboOption(コンボ追加オプション.全てを追加, dt)

            If dt IsNot Nothing Then
                SetComboBox(comboBox, dt)
            End If

            'コンボボックス３
            comboBox = Me.cboCd_ku3
            dt = KLib.DebugUtil.MakeData.DataTableForComboBox
            AddComboOption(コンボ追加オプション.未選択を追加, dt)

            If dt IsNot Nothing Then
                SetComboBox(comboBox, dt)
            End If

        Catch ex As Exception
            Throw New Exception(comboBox.Name & " コンボボックスのセットでエラーが発生しました。", ex)
        End Try

    End Sub

    Private count As Integer

    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button1.Click

        '選択の変更
        Select Case count
            Case 0
                ChangeSelected(Me.cboCd_ku, KLib.App.Control.ComboKeyOption.display, "山田1")
            Case 1
                ChangeSelected(Me.cboCd_ku, KLib.App.Control.ComboKeyOption.index, 1)
            Case 2
                ChangeSelected(Me.cboCd_ku, KLib.App.Control.ComboKeyOption.value, 30)
            Case 3
                Me.cboCd_ku.SelectedIndex = GetIndexByDisplay(Me.cboCd_ku, "山田4")
            Case 4
                Me.cboCd_ku.SelectedIndex = GetIndexByValue(Me.cboCd_ku, "50")
            Case Else
                count = -1
        End Select

        count += 1

    End Sub

    Private count2 As Integer

    Private Sub Button2_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button2.Click

        Select Case count2
            Case 0
                Dim index As Integer = 0
                Me.lblIndex.Text = index.ToString
                Me.lblDisplay.Text = GetDisplayByIndex(Me.cboCd_ku, index)
                Me.lblValue.Text = GetValueByIndex(Me.cboCd_ku, index)
            Case 1
                Dim display As String = "山田2"
                Me.lblIndex.Text = GetIndexByDisplay(Me.cboCd_ku, display).ToString()
                Me.lblDisplay.Text = display
                Me.lblValue.Text = GetValueByDisplay(Me.cboCd_ku, display)
            Case 2
                Dim value As String = "30"
                Me.lblIndex.Text = GetIndexByValue(Me.cboCd_ku, value).ToString()
                Me.lblDisplay.Text = GetDisplayByValue(Me.cboCd_ku, value)
                Me.lblValue.Text = value
            Case Else
                count2 = -1
        End Select

        count2 += 1

    End Sub

    Private Sub btnOutput_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles btnOutput.Click

        CheckCombo(Me.cboCd_ku)

    End Sub

End Class
