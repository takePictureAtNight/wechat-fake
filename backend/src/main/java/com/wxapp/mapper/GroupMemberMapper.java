package com.wxapp.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.wxapp.dto.GroupMemberVo;
import com.wxapp.entity.GroupMember;
import java.util.List;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

@Mapper
public interface GroupMemberMapper extends BaseMapper<GroupMember> {

  @Select(
      """
      SELECT COUNT(1) FROM group_member gm1
      INNER JOIN group_member gm2 ON gm1.group_id = gm2.group_id
      WHERE gm1.user_id = #{u1} AND gm2.user_id = #{u2}
      """)
  int countSharedGroups(@Param("u1") Long u1, @Param("u2") Long u2);

  @Select(
      """
      SELECT
        gm.user_id AS userId,
        u.username AS username,
        u.nickname AS nickname,
        gm.role_in_group AS roleInGroup
      FROM group_member gm
      INNER JOIN sys_user u ON u.id = gm.user_id
      WHERE gm.group_id = #{groupId}
      ORDER BY (gm.role_in_group = 'OWNER') DESC, gm.joined_at ASC
      """)
  List<GroupMemberVo> listMembers(@Param("groupId") Long groupId);
}
