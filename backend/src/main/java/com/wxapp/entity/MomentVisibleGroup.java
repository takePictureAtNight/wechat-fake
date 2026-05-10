package com.wxapp.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

@Data
@TableName("moment_visible_group")
public class MomentVisibleGroup {
  private Long momentId;
  private Long groupId;
}
