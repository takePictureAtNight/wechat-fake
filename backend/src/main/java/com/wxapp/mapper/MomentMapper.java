package com.wxapp.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.wxapp.entity.Moment;
import java.util.List;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

@Mapper
public interface MomentMapper extends BaseMapper<Moment> {

  @Select(
      """
      SELECT m.* FROM moment m
      WHERE m.user_id = #{viewer}
      OR (
        m.user_id <> #{viewer}
        AND m.visibility = 'ALL'
        AND EXISTS (
          SELECT 1 FROM friend_link fl
          WHERE fl.user_a = LEAST(m.user_id, #{viewer}) AND fl.user_b = GREATEST(m.user_id, #{viewer})
        )
      )
      OR (
        m.user_id <> #{viewer}
        AND m.visibility = 'GROUPS'
        AND EXISTS (
          SELECT 1 FROM moment_visible_group mvg
          INNER JOIN group_member gm ON gm.group_id = mvg.group_id AND gm.user_id = #{viewer}
          WHERE mvg.moment_id = m.id
        )
      )
      ORDER BY m.created_at DESC
      """)
  List<Moment> listVisibleForUser(@Param("viewer") Long viewerId);

  /**
   * 与 {@link #listVisibleForUser} 可见规则一致：本人动态、好友 ALL、同群 GROUPS；SELF 仅本人。
   */
  @Select(
      """
      SELECT COUNT(1) FROM moment m
      WHERE m.id = #{momentId}
      AND (
        m.user_id = #{viewer}
        OR (
          m.user_id <> #{viewer}
          AND m.visibility = 'ALL'
          AND EXISTS (
            SELECT 1 FROM friend_link fl
            WHERE fl.user_a = LEAST(m.user_id, #{viewer}) AND fl.user_b = GREATEST(m.user_id, #{viewer})
          )
        )
        OR (
          m.user_id <> #{viewer}
          AND m.visibility = 'GROUPS'
          AND EXISTS (
            SELECT 1 FROM moment_visible_group mvg
            INNER JOIN group_member gm ON gm.group_id = mvg.group_id AND gm.user_id = #{viewer}
            WHERE mvg.moment_id = m.id
          )
        )
      )
      """)
  int countVisibleToUser(@Param("momentId") Long momentId, @Param("viewer") Long viewer);

  /**
   * 当前用户点过赞、且仍满足动态可见性规则的动态，按点赞时间倒序（最近点的在前）。
   */
  @Select(
      """
      SELECT m.* FROM moment m
      INNER JOIN moment_like ml ON ml.moment_id = m.id AND ml.user_id = #{viewer}
      WHERE (
        m.user_id = #{viewer}
        OR (
          m.user_id <> #{viewer}
          AND m.visibility = 'ALL'
          AND EXISTS (
            SELECT 1 FROM friend_link fl
            WHERE fl.user_a = LEAST(m.user_id, #{viewer}) AND fl.user_b = GREATEST(m.user_id, #{viewer})
          )
        )
        OR (
          m.user_id <> #{viewer}
          AND m.visibility = 'GROUPS'
          AND EXISTS (
            SELECT 1 FROM moment_visible_group mvg
            INNER JOIN group_member gm ON gm.group_id = mvg.group_id AND gm.user_id = #{viewer}
            WHERE mvg.moment_id = m.id
          )
        )
      )
      ORDER BY ml.created_at DESC
      """)
  List<Moment> listLikedVisibleForUser(@Param("viewer") Long viewerId);
}
