using UnityEngine;
using UnityEngine.UI;

public class CustomCenterLayoutGroup : GridLayoutGroup
{
    public override void CalculateLayoutInputHorizontal()
    {
        base.CalculateLayoutInputHorizontal();
    }

    public override void CalculateLayoutInputVertical()
    {
        base.CalculateLayoutInputVertical();
    }

    public override void SetLayoutHorizontal()
    {
        // 留空，布局已在CalculateLayoutInputHorizontal中处理
        SetCellsAlongAxis();
    }

    public override void SetLayoutVertical()
    {
        //base.SetLayoutVertical();
    }

    private void SetCellsAlongAxis()
    {
        var rectChildrenCount = rectChildren.Count;

        float width = rectTransform.rect.size.x;
        
        float height = rectTransform.rect.size.y;
    
        int cellCountX = 1;
        int cellCountY = 1;
        if (m_Constraint == Constraint.FixedColumnCount)
        {
            cellCountX = m_ConstraintCount;
            if (rectChildrenCount > cellCountX)
                cellCountY = rectChildrenCount / cellCountX + (rectChildrenCount % cellCountX > 0 ? 1 : 0);
        }
        else if (m_Constraint == Constraint.FixedRowCount)
        {
            cellCountY = m_ConstraintCount;
            if (rectChildrenCount > cellCountY)
                cellCountX = rectChildrenCount / cellCountY + (rectChildrenCount % cellCountY > 0 ? 1 : 0);
        }
    
        int cornerX = (int)startCorner % 2;
        int cornerY = (int)startCorner / 2;

        int cellsPerMainAxis, actualCellCountX, actualCellCountY;
        if (startAxis == Axis.Horizontal)
        {
            cellsPerMainAxis = cellCountX;
            actualCellCountX = Mathf.Clamp(cellCountX, 1, rectChildrenCount);
            if (m_Constraint == Constraint.FixedRowCount)
                actualCellCountY = Mathf.Min(cellCountY, rectChildrenCount);
            else
                actualCellCountY = Mathf.Clamp(cellCountY, 1, Mathf.CeilToInt(rectChildrenCount / (float)cellsPerMainAxis));
        }
        else
        {
            cellsPerMainAxis = cellCountY;
            actualCellCountY = Mathf.Clamp(cellCountY, 1, rectChildrenCount);
            if (m_Constraint == Constraint.FixedColumnCount)
                actualCellCountX = Mathf.Min(cellCountX, rectChildrenCount);
            else
                actualCellCountX = Mathf.Clamp(cellCountX, 1, Mathf.CeilToInt(rectChildrenCount / (float)cellsPerMainAxis));
        }
    
        Vector2 requiredSpace = new Vector2(
            actualCellCountX * cellSize.x + (actualCellCountX - 1) * spacing.x,
            actualCellCountY * cellSize.y + (actualCellCountY - 1) * spacing.y
        );
        Vector2 startOffset = new Vector2(
            GetStartOffset(0, requiredSpace.x),
            GetStartOffset(1, requiredSpace.y)
        );

        int totalRows = Mathf.CeilToInt((float)rectChildrenCount / cellsPerMainAxis);

        // 设置子物体位置
        for (int i = 0; i < rectChildrenCount; i++)
        {
            int positionX;
            int positionY;
        
            if (startAxis == Axis.Horizontal)
            {
                positionX = i % cellsPerMainAxis;
                positionY = i / cellsPerMainAxis;
            }
            else
            {
                positionX = i / cellsPerMainAxis;
                positionY = i % cellsPerMainAxis;
            }

            if (cornerX == 1)
                positionX = actualCellCountX - 1 - positionX;
            if (cornerY == 1)
                positionY = actualCellCountY - 1 - positionY;

            float xPos;
            // 如果是最后一行且未填满，计算居中偏移
            if (positionY == totalRows - 1 && rectChildrenCount % cellsPerMainAxis != 0)
            {
                int lastRowCount = rectChildrenCount % cellsPerMainAxis; // 最后一行的子物体数量
                float lastRowWidth = lastRowCount * cellSize[0] + (lastRowCount - 1) * spacing[0]; // 最后一行的总宽度
                float lastRowOffsetX = (width - lastRowWidth) / 2; // 最后一行的偏移量
                xPos = lastRowOffsetX + positionX * (cellSize[0] + spacing[0]);
            }
            else
            {
                xPos = startOffset.x + positionX * (cellSize[0] + spacing[0]); // 完整行的位置
            }

            float yPos = startOffset.y + positionY * (cellSize[1] + spacing[1]);

            // 为所有子物体设置位置
            SetChildAlongAxis(rectChildren[i], 0, xPos, cellSize[0]);
            SetChildAlongAxis(rectChildren[i], 1, yPos, cellSize[1]);
        }
    }
}