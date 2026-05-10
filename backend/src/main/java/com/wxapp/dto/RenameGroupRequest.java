package com.wxapp.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import lombok.Data;

@Data
public class RenameGroupRequest {
  @NotBlank
  @Size(max = 128)
  private String name;
}

