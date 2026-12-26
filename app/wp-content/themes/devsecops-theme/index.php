<?php
/**
 * Gabarit principal.
 *
 * @package devsecops-theme
 */

if ( ! defined( 'ABSPATH' ) ) {
	exit;
}

get_header();
?>
<main class="site-main">
	<?php if ( have_posts() ) : ?>
		<?php
		while ( have_posts() ) :
			the_post();
			?>
			<article <?php post_class( 'entry' ); ?>>
				<h2>
					<a href="<?php the_permalink(); ?>"><?php the_title(); ?></a>
				</h2>
				<p><?php echo devsecops_safe_excerpt(); // phpcs:ignore WordPress.Security.EscapeOutput.OutputNotEscaped -- deja echappe. ?></p>
			</article>
		<?php endwhile; ?>
		<?php the_posts_pagination(); ?>
	<?php else : ?>
		<p><?php esc_html_e( 'Aucun contenu a afficher.', 'devsecops-theme' ); ?></p>
	<?php endif; ?>
</main>
<?php
get_footer();
