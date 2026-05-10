package com.wxapp.dto;

import com.fasterxml.jackson.annotation.JsonProperty;
import java.time.LocalDateTime;
import lombok.Data;

@Data
public class GroupVo {
  private Long id;
  private String name;
  private String avatarUrl;
  private Long ownerUserId;

  /**
   * Lombok 生成 {@code isIAmOwner()}，部分 Jackson 版本会序列化成 {@code IAmOwner} 等非预期字段名；
   * 显式指定，保证前端稳定拿到 {@code iAmOwner}。
   */
  @JsonProperty("iAmOwner")
  private boolean iAmOwner;

  private LocalDateTime createdAt;
}
