package com.wxapp.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import lombok.Data;

@Data
public class CreateGroupRequest {
  @NotBlank
  @Size(max = 128)
  private String name;

  @Size(max = 2_000_000)
  private String avatarUrl;
}
