package com.wxapp.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import java.time.LocalDateTime;
import lombok.Data;

@Data
@TableName("moment")
public class Moment {
  @TableId(type = IdType.AUTO)
  private Long id;
  private Long userId;
  private String content;
  private String imageUrls;
  /** ALL, SELF, GROUPS */
  private String visibility;
  private LocalDateTime createdAt;
}
