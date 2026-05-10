package com.wxapp.dto;

import java.time.LocalDateTime;
import lombok.AllArgsConstructor;
import lombok.Data;

@Data
@AllArgsConstructor
public class InviteCodeVo {
  private String code;
  private Long groupId;
  private LocalDateTime createdAt;
}
